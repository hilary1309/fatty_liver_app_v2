"""
Fatty liver screening API (FastAPI).

Runs the MobileNetV2 model from the paper (float16 TensorFlow Lite) on an
uploaded B-mode liver ultrasound image and returns the probability of fatty
liver. Research prototype / screening aid only - not a diagnostic device.

Secrets are read from environment variables (never write them in this file):
    MONGODB_URI     MongoDB connection string (optional; without it, results
                    are kept in memory and lost on restart)
    CLOUDINARY_URL  cloudinary://<api_key>:<api_secret>@<cloud_name>
                    (optional; without it, images are not stored online)
"""
import io
import logging
import os
import time
from datetime import datetime, timezone

import numpy as np
from bson import ObjectId
from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from PIL import Image

try:
    from ai_edge_litert.interpreter import Interpreter
except ImportError:                                   # fallback if full TensorFlow is installed
    from tensorflow.lite import Interpreter

HERE = os.path.dirname(os.path.abspath(__file__))
MODEL_PATH = os.path.join(HERE, "fatty_liver_mobilenetv2_fp16.tflite")
MASK_PATH = os.path.join(HERE, "fan_mask.npy")
MODEL_VERSION = "mobilenetv2-byra-fp16-v1"

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger("liver")

# ------------------------------------------------------------------ model
interpreter = Interpreter(model_path=MODEL_PATH)
interpreter.allocate_tensors()
_IN = interpreter.get_input_details()[0]
_OUT = interpreter.get_output_details()[0]

FAN_MASK = np.load(MASK_PATH)                         # (434, 636) bool, ultrasound sector
CROP = (15, 361, 39, 597)                             # y0, y1, x0, x1 of the sector
TRAINING_SIZE = FAN_MASK.shape                        # (height, width) of the training images
THRESHOLD = 0.5

DISCLAIMER = ("Screening aid only - not a diagnosis. The model was trained on 55 patients "
              "scanned with one ultrasound machine (GE Vivid E9). Results must be confirmed "
              "by a qualified clinician.")


def preprocess(img: Image.Image):
    """Same steps as the paper (Section 3.3): mask on-screen markings, crop to the
    ultrasound sector, resize to 224x224, grey -> 3 channels, values 0-255."""
    grey = np.asarray(img.convert("L"), dtype=np.float32)
    if grey.shape == TRAINING_SIZE:
        y0, y1, x0, x1 = CROP
        sector = (grey * FAN_MASK)[y0:y1, x0:x1]
        matches_training_format = True
    else:
        # Other scanners/layouts: the training mask does not apply, so the
        # whole image is used and the user is warned that the result is less reliable.
        sector = grey
        matches_training_format = False
    resized = resize_bilinear(sector, 224, 224).astype(np.uint8).astype(np.float32)
    x = np.repeat(resized[..., None], 3, axis=-1)[None]   # (1, 224, 224, 3)
    return x, matches_training_format


def resize_bilinear(a: np.ndarray, out_h: int, out_w: int) -> np.ndarray:
    """Bilinear resize identical to tf.image.resize(method="bilinear", antialias=False),
    which was used in training (half-pixel centres, no smoothing)."""
    in_h, in_w = a.shape
    def coords(n_out, n_in):
        c = (np.arange(n_out, dtype=np.float64) + 0.5) * (n_in / n_out) - 0.5
        c = np.clip(c, 0, n_in - 1)
        lo = np.floor(c).astype(int)
        hi = np.minimum(lo + 1, n_in - 1)
        return lo, hi, (c - lo).astype(np.float32)
    y0, y1, wy = coords(out_h, in_h)
    x0, x1, wx = coords(out_w, in_w)
    a = a.astype(np.float32)
    top = a[y0][:, x0] * (1 - wx) + a[y0][:, x1] * wx
    bot = a[y1][:, x0] * (1 - wx) + a[y1][:, x1] * wx
    return top * (1 - wy[:, None]) + bot * wy[:, None]


def predict(img: Image.Image) -> dict:
    x, ok_format = preprocess(img)
    interpreter.set_tensor(_IN["index"], x)
    interpreter.invoke()
    p_fatty = float(interpreter.get_tensor(_OUT["index"]).ravel()[0])
    fatty = p_fatty >= THRESHOLD
    confidence = p_fatty if fatty else 1.0 - p_fatty  # confidence in the class that was predicted
    if fatty:
        label = "Fatty liver suspected"
        advice = ("Signs consistent with fatty liver. Please see a doctor for further "
                  "assessment (for example blood tests, repeat ultrasound or elastography).")
    else:
        label = "No fatty liver detected"
        advice = ("No signs of fatty liver were detected. This does not rule out liver disease; "
                  "seek medical advice if you have symptoms or risk factors.")
    warning = None if ok_format else (
        "This image does not match the format the model was trained on "
        f"({TRAINING_SIZE[1]}x{TRAINING_SIZE[0]} pixels, GE Vivid E9). The result may be unreliable.")
    return dict(label=label, probability_fatty=round(p_fatty, 4), confidence=round(confidence, 4),
                advice=advice, warning=warning, matches_training_format=ok_format)


# ------------------------------------------------------------------ storage (optional)
collection = None
if os.environ.get("MONGODB_URI"):
    from pymongo import MongoClient
    # Short timeouts: if the database is unreachable, fail in seconds instead of hanging for 30 s+.
    _client = MongoClient(os.environ["MONGODB_URI"], serverSelectionTimeoutMS=5000,
                          connectTimeoutMS=5000, socketTimeoutMS=10000)
    collection = _client[os.environ.get("MONGODB_DB", "Fatty_liver_db")][
        os.environ.get("MONGODB_COLLECTION", "LiverDisease")]
_memory_store: list = []                              # used when MONGODB_URI is not set

cloudinary_enabled = bool(os.environ.get("CLOUDINARY_URL"))
if cloudinary_enabled:
    import cloudinary
    import cloudinary.uploader                        # reads CLOUDINARY_URL automatically


def store_image(image_bytes: bytes):
    """Uploads the image to Cloudinary. A failed upload never blocks the result."""
    if not cloudinary_enabled:
        return None
    try:
        # Send a compressed JPEG copy: much smaller than the PNG, so the upload is faster.
        img = Image.open(io.BytesIO(image_bytes)).convert("L")
        buf = io.BytesIO()
        img.save(buf, format="JPEG", quality=85)
        return cloudinary.uploader.upload(buf.getvalue(), timeout=20)["secure_url"]
    except Exception as e:
        log.warning("Cloudinary upload failed: %s", e)
        return None


def save(record: dict):
    """Saves the result. A database error is logged; the user still gets the result."""
    if collection is None:
        _memory_store.append(record)
        return True
    try:
        collection.insert_one(record)
        return True
    except Exception as e:
        log.warning("MongoDB insert failed: %s", e)
        return False


def _clean(r: dict) -> dict:
    r["_id"] = str(r.get("_id"))                      # older records use ObjectId, which JSON cannot encode
    if isinstance(r.get("timestamp"), datetime):
        r["timestamp"] = r["timestamp"].isoformat()
    return r


def load_all():
    if collection is None:
        return [_clean(dict(r)) for r in reversed(_memory_store)]
    try:
        rows = list(collection.find({}).sort("timestamp", -1).limit(200))
    except Exception as e:
        log.warning("MongoDB read failed: %s", e)
        raise HTTPException(status_code=503, detail="History is unavailable right now (database not reachable).")
    return [_clean(r) for r in rows]


# ------------------------------------------------------------------ API
app = FastAPI(title="Fatty liver screening API", version=MODEL_VERSION)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])


@app.get("/")
def health():
    return {"status": "ok", "model_version": MODEL_VERSION, "disclaimer": DISCLAIMER}


@app.post("/detection")
async def post_detection(file: UploadFile = File(...)):
    t0 = time.perf_counter()
    image_bytes = await file.read()
    try:
        img = Image.open(io.BytesIO(image_bytes))
        img.load()
    except Exception:
        raise HTTPException(status_code=400, detail="The uploaded file is not a readable image.")

    r = predict(img)
    t_model = time.perf_counter()
    record = {
        "_id": str(ObjectId()),
        "timestamp": datetime.now(timezone.utc),
        "model_version": MODEL_VERSION,
        "highest_confidence_class": r["label"],
        "highest_confidence_score": r["confidence"],
        "probability_fatty": r["probability_fatty"],
        "suggestions": r["advice"],
        "warning": r["warning"],
        "image_url": store_image(image_bytes),
        "disclaimer": DISCLAIMER,
    }
    t_upload = time.perf_counter()
    saved = save(dict(record))
    t_end = time.perf_counter()
    log.info("detection: model %.0f ms, image upload %.0f ms, database %.0f ms, total %.0f ms",
             (t_model - t0) * 1000, (t_upload - t_model) * 1000, (t_end - t_upload) * 1000, (t_end - t0) * 1000)
    record["saved"] = saved
    record["timestamp"] = record["timestamp"].isoformat()
    # Extra keys kept for compatibility with the existing Flutter app
    record.update({"Class Name": r["label"], "Confidence Score": r["confidence"],
                   "Suggestions": [r["advice"]], "Image URL": record["image_url"]})
    return record


@app.get("/get_predictions")
def get_predictions():
    return {"predictions": load_all()}


@app.delete("/delete_prediction/{prediction_id}")
def delete_prediction(prediction_id: str):
    if collection is not None:
        ids = [prediction_id]
        if ObjectId.is_valid(prediction_id):
            ids.append(ObjectId(prediction_id))           # older records
        try:
            deleted = collection.delete_one({"_id": {"$in": ids}}).deleted_count
        except Exception as e:
            log.warning("MongoDB delete failed: %s", e)
            raise HTTPException(status_code=503, detail="Could not reach the database. Try again later.")
    else:
        before = len(_memory_store)
        _memory_store[:] = [r for r in _memory_store if r["_id"] != prediction_id]
        deleted = before - len(_memory_store)
    if not deleted:
        raise HTTPException(status_code=404, detail="Prediction not found")
    return {"status": "success", "statusCode": 200, "message": "Prediction deleted", "data": None}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=int(os.environ.get("PORT", 8000)))