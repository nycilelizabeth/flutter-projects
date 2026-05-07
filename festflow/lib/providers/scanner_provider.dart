import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:festflow/core/constants/app_constants.dart';
import 'package:festflow/core/network/api_client.dart';
import 'package:festflow/data/models/models.dart';

enum ScanState { idle, scanning, processing, result }

class ScannerProvider extends ChangeNotifier {
  ScanState _state = ScanState.idle;
  ScanResult? _lastResult;
  String _mode = AppConstants.scannerModeCheckin;
  bool _isOnline = true;
  List<OfflineScan> _offlineQueue = [];
  int _todayScans = 0;
  bool _isSyncing = false;

  ScanState get state => _state;
  ScanResult? get lastResult => _lastResult;
  String get mode => _mode;
  bool get isOnline => _isOnline;
  List<OfflineScan> get offlineQueue => _offlineQueue;
  int get todayScans => _todayScans;
  bool get isSyncing => _isSyncing;
  bool get isCheckinMode => _mode == AppConstants.scannerModeCheckin;

  void setMode(String mode) {
    _mode = mode;
    notifyListeners();
  }

  void setOnlineStatus(bool online) {
    _isOnline = online;
    notifyListeners();
    if (online) syncOfflineScans();
  }

  Future<void> init() async {
    await _loadOfflineQueue();
  }

  Future<void> _loadOfflineQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.offlineScansKey);
    if (raw != null) {
      final list = jsonDecode(raw) as List;
      _offlineQueue = list.map((e) => OfflineScan.fromJson(e)).toList();
    }
  }

  Future<void> _saveOfflineQueue() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.offlineScansKey, jsonEncode(_offlineQueue.map((e) => e.toJson()).toList()));
  }

  Future<ScanResult?> processScan(String qrCode) async {
    _state = ScanState.processing;
    notifyListeners();

    if (!_isOnline) {
      return _handleOfflineScan(qrCode);
    }

    // FIX #4: API doc requires 'qr_string' not 'qr_code'.
    // 'mode' is NOT sent to scan.php — server auto-detects delegate vs guest.
    final response = await ApiClient.post(AppConstants.scanEndpoint, {
      'qr_string': qrCode,
    });

    if (response.success) {
      _lastResult = ScanResult.fromJson(response.data!);
    } else if (response.statusCode == 0) {
      // Network error – fall back to offline
      return _handleOfflineScan(qrCode);
    } else {
      _lastResult = ScanResult(status: 'invalid', message: response.error ?? 'Scan failed');
    }

    _todayScans++;
    _state = ScanState.result;
    notifyListeners();
    return _lastResult;
  }

  ScanResult _handleOfflineScan(String qrCode) {
    final scan = OfflineScan(
      qrCode: qrCode,
      mode: _mode,
      scannedAt: DateTime.now().toIso8601String(),
      deviceId: 'device_local',
    );
    _offlineQueue.add(scan);
    _saveOfflineQueue();
    _todayScans++;

    _lastResult = ScanResult(status: 'success', message: 'Scanned offline – will sync when connected');
    _state = ScanState.result;
    notifyListeners();
    return _lastResult!;
  }

  Future<void> syncOfflineScans() async {
    final pending = _offlineQueue.where((s) => !s.synced).toList();
    if (pending.isEmpty || _isSyncing) return;

    _isSyncing = true;
    notifyListeners();

    for (final scan in pending) {
      // FIX #4: use 'qr_string' key to match API doc.
      // FIX #3: only mark synced=true when server confirmed success.
      // If it fails, leave synced=false so it gets retried next time.
      final response = await ApiClient.post(AppConstants.scanEndpoint, {
        'qr_string': scan.qrCode,
        'scanned_at': scan.scannedAt,
        'device_id': scan.deviceId,
        'offline_sync': true,
      });
      if (response.success) {
        // Server accepted it — mark as done permanently
        scan.synced     = true;
        scan.syncResult = 'synced';
      } else {
        // Server rejected or network failed — leave synced=false so it retries
        scan.syncResult = response.error ?? 'failed';
      }
    }

    await _saveOfflineQueue();
    _isSyncing = false;
    notifyListeners();
  }

  void resetState() {
    _state = ScanState.idle;
    _lastResult = null;
    notifyListeners();
  }
}