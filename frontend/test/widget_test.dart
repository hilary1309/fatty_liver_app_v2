import 'package:flutter_test/flutter_test.dart';
import 'package:liver_screen/data/scan_result.dart';

void main() {
  test('parses a current-model result', () {
    final scan = ScanResult.fromJson({
      '_id': 'abc',
      'highest_confidence_class': 'Fatty liver suspected',
      'highest_confidence_score': 0.82,
      'probability_fatty': 0.82,
      'suggestions': ['Confirm with a clinician.'],
      'timestamp': '2026-12-01T10:00:00+00:00',
    });
    expect(scan.isCurrentModel, isTrue);
    expect(scan.fattySuspected, isTrue);
    expect(scan.advice, 'Confirm with a clinician.');
  });

  test('handles a legacy record without probability', () {
    final scan = ScanResult.fromJson({'_id': 'x', 'highest_confidence_class': 'Fatty'});
    expect(scan.isCurrentModel, isFalse);
    expect(scan.fattySuspected, isFalse);
  });
}
