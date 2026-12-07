# Fatty Liver Screening Aid: app (rebuilt for the new model)

Two parts:

- `backend/`: FastAPI server that runs the MobileNetV2 model from the paper (`fatty_liver_mobilenetv2_fp16.tflite`, 4.5 MB).
- `frontend/`: Flutter app (Android) that uploads an image to the server and shows the result.

> Research prototype and screening aid only. Not a medical device and not a diagnosis.

---

## STEP 0: Secure your accounts (do this first)

The old `main.py` contained your MongoDB password and Cloudinary API secret in plain text.
Treat both as leaked.

1. **MongoDB Atlas** → Database Access → your user → **Edit** → set a **new password**.
2. **Cloudinary** → Settings → API Keys → **generate a new API key/secret** and delete the old one.
3. If the old backend is on GitHub, the secrets stay in its history even after you edit the file.
   Make that repository **private**, or delete it and push this new backend to a fresh repository.

The new backend never stores secrets in code. It reads them from environment variables.

---

## STEP 1: Run the backend on your computer (to test)

```bash
cd backend
python -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn main:app --reload
```

Open http://127.0.0.1:8000/docs, try **POST /detection** with an ultrasound image, and check the result.

Without `MONGODB_URI` and `CLOUDINARY_URL`, results are kept in memory and images are not stored online.
That is fine for testing.

To use your database and image storage locally, copy `.env.example` to `.env`, fill in the **new** values, and run:
```bash
export $(cat .env | xargs)          # Windows PowerShell: set each variable with $env:NAME="value"
uvicorn main:app --reload
```

## STEP 2: Deploy the backend on Render

1. Push the `backend` folder to a GitHub repository (private is fine). `.gitignore` already excludes `.env` and `.venv`.
2. On Render, open your existing service (`liver-disease-prediction-backend-1`) or create a new **Web Service** from that repository.
3. Settings:
   - Build command: `pip install -r requirements.txt`
   - Start command: `uvicorn main:app --host 0.0.0.0 --port $PORT`
   - Python version: 3.11 or 3.12
4. **Environment** tab, add:
   - `MONGODB_URI` = your connection string with the **new** password
   - `CLOUDINARY_URL` = `cloudinary://<api_key>:<api_secret>@<cloud_name>` with the **new** key
5. Deploy, then open `https://<your-service>.onrender.com/`. You should see `"status": "ok"`.

Old scans in your database came from the old YOLO model, and their confidence scores are wrong.
Delete them in MongoDB Atlas (Browse Collections → `LiverDisease` → delete documents) so they don't mix with new results.

## STEP 3: Run the Flutter app

1. The server address is in `frontend/lib/config.dart` (`AppConfig.apiBaseUrl`).
   - Render: leave it as it is (change it only if your Render URL is different).
   - Testing with your laptop and an Android emulator: `http://10.0.2.2:8000`
2. Then:
```bash
cd frontend
flutter pub get
flutter run
```

## What changed

| | Old app | New app |
| --- | --- | --- |
| Model | YOLO detector (`best.onnx`), not the model in the paper | MobileNetV2 from the paper, float16 TFLite |
| Preprocessing | resize whole image to 640×640 | same as the paper: mask on-screen markings, crop the sector, resize to 224×224 |
| Confidence | always showed the "UnHealthy" score, even for "Healthy" (for example "Healthy, 0.22") | confidence of the predicted class (always ≥ 50%) plus the probability of fatty liver |
| Wording | "Take Medication, Seek medical care" | screening-aid wording that advises seeing a doctor, plus a disclaimer on every result |
| Unsupported images | no check | warning when the image does not match the training format |
| Secrets | written in `main.py` | environment variables only |
| Result after upload | not shown | full result screen with probability scale, warning and next step |
| Interface | stock photo landing page, purple accents, nested apps | rebuilt: Scan / History / About tabs, neutral clinical theme, swipe to delete, clear error and empty states |
| Identifiers | `ldp_prediction`, `com.example`, personal Apple team ID | `Liver Screen`, `app.liverscreen`, no signing team |

Tested: the backend gives the same patient-level decisions as the full model for all 55 patients in the dataset, in about 27 ms per image.
