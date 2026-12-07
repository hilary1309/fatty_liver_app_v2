# Liver Screen (mobile app)

Flutter client for the fatty-liver ultrasound screening model. The phone sends a B-mode
liver image to the analysis server (`../backend`), which runs the MobileNetV2 model and
returns the probability of steatosis.

> Research prototype. Not a medical device and not for diagnosis.

## Run

```bash
flutter pub get
flutter run
```

The server address is set in `lib/config.dart` (`AppConfig.apiBaseUrl`).
For a server running on your own computer with the Android emulator, use `http://10.0.2.2:8000`.

## Structure

```
lib/
  config.dart               server URL, threshold, disclaimer
  data/
    scan_result.dart        response model (handles older records without a probability)
    scan_repository.dart    HTTP calls and user-facing error messages
  state/
    scan_controller.dart    ChangeNotifier: analyse, history, delete
  ui/
    theme.dart              colours, spacing, type scale
    home_shell.dart         bottom navigation (Scan / History / About)
    screens/                scan, result, history, about
    widgets/                panels, notices, probability scale, outcome tag
```

Dependencies: `dio`, `provider`, `file_picker`, `intl`.

## Platform identifiers

- Android application ID / iOS bundle ID: `app.liverscreen`. Change it before publishing to a store.
- iOS signing team is not set; choose your own team in Xcode (Runner → Signing & Capabilities).
