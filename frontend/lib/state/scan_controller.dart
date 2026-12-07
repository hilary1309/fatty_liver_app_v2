import 'dart:io';

import 'package:flutter/foundation.dart';

import '../data/scan_repository.dart';
import '../data/scan_result.dart';

enum LoadStatus { idle, loading, ready, failed }

/// State for analysing a new image and for the scan history.
class ScanController extends ChangeNotifier {
  ScanController(this._repository);

  final ScanRepository _repository;

  // ---- new scan
  bool _analysing = false;
  bool get analysing => _analysing;

  /// Sends [image] for analysis. Throws [AppException] with a user-facing message.
  Future<ScanResult> analyse(File image) async {
    _analysing = true;
    notifyListeners();
    try {
      final result = await _repository.analyse(image);
      _history = [result, ..._history];
      return result;
    } finally {
      _analysing = false;
      notifyListeners();
    }
  }

  // ---- history
  List<ScanResult> _history = const [];
  List<ScanResult> get history => _history;

  LoadStatus _historyStatus = LoadStatus.idle;
  LoadStatus get historyStatus => _historyStatus;

  String? _historyError;
  String? get historyError => _historyError;

  Future<void> loadHistory() async {
    _historyStatus = LoadStatus.loading;
    _historyError = null;
    notifyListeners();
    try {
      _history = await _repository.fetchAll();
      _historyStatus = LoadStatus.ready;
    } on AppException catch (e) {
      _historyError = e.message;
      _historyStatus = LoadStatus.failed;
    }
    notifyListeners();
  }

  /// Removes a scan. Restores it and rethrows if the server refuses.
  Future<void> delete(ScanResult scan) async {
    final before = _history;
    _history = _history.where((s) => s.id != scan.id).toList();
    notifyListeners();
    try {
      await _repository.delete(scan.id);
    } on AppException {
      _history = before;
      notifyListeners();
      rethrow;
    }
  }
}
