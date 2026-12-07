/// App-wide configuration.
class AppConfig {
  AppConfig._();

  /// Address of the analysis server (FastAPI).
  ///  - Render:                         https://liver-disease-prediction-backend-1.onrender.com
  ///  - Local server + Android emulator: http://10.0.2.2:8000
  static const String apiBaseUrl = 'https://liver-disease-prediction-backend-1.onrender.com';
  ///static const String apiBaseUrl = 'http://10.0.2.2:8000';

  static const String appName = 'Liver Screen';
  static const String appVersion = '2.0.0';

  /// Probability at or above which a scan is reported as "fatty liver suspected".
  static const double threshold = 0.5;

  static const String disclaimer =
      'Screening aid only, not a diagnosis. The model was trained on images from 55 patients '
      'scanned with one ultrasound machine. Results must be confirmed by a qualified clinician.';
}
