import '../config.dart';

/// One analysed scan, as returned by POST /detection and GET /get_predictions.
class ScanResult {
  const ScanResult({
    required this.id,
    required this.label,
    this.timestamp,
    this.probabilityFatty,
    this.confidence,
    this.advice,
    this.warning,
    this.imageUrl,
    this.modelVersion,
  });

  final String id;
  final String label;
  final DateTime? timestamp;

  /// Model probability of fatty liver, 0-1. Null for scans made with the old model.
  final double? probabilityFatty;

  /// Confidence in the reported label, 0-1.
  final double? confidence;
  final String? advice;

  /// Set by the server when the image does not match the training format.
  final String? warning;
  final String? imageUrl;
  final String? modelVersion;

  /// True when this scan came from the current model (older records lack a probability).
  bool get isCurrentModel => probabilityFatty != null;

  bool get fattySuspected => (probabilityFatty ?? 0) >= AppConfig.threshold;

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    double? asDouble(Object? v) => v is num ? v.toDouble() : null;
    final rawTime = json['timestamp'];
    final rawAdvice = json['suggestions'];
    return ScanResult(
      id: (json['_id'] ?? '').toString(),
      label: (json['highest_confidence_class'] ?? 'Unknown').toString(),
      timestamp: rawTime is String ? DateTime.tryParse(rawTime) : null,
      probabilityFatty: asDouble(json['probability_fatty']),
      confidence: asDouble(json['highest_confidence_score']),
      advice: rawAdvice is List
          ? (rawAdvice.isEmpty ? null : rawAdvice.first.toString())
          : rawAdvice?.toString(),
      warning: json['warning'] as String?,
      imageUrl: json['image_url'] as String?,
      modelVersion: json['model_version'] as String?,
    );
  }
}
