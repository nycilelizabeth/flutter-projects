import 'dart:async';
import 'package:flutter/material.dart';
import 'package:festflow/core/constants/app_constants.dart';
import 'package:festflow/core/network/api_client.dart';
import 'package:festflow/data/models/models.dart';

class DashboardProvider extends ChangeNotifier {
  DashboardResponse? _data;
  bool _loading = false;
  String? _error;
  Timer? _pollTimer;

  DashboardResponse? get data => _data;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> fetchDashboard() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();

    final response = await ApiClient.get(AppConstants.dashboardEndpoint);
    if (response.success) {
      _data = DashboardResponse.fromJson(response.data!);
      _error = null;
    } else {
      _error = response.error;
    }
    _loading = false;
    notifyListeners();
  }

  void startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(AppConstants.dashboardPollInterval, (_) => fetchDashboard());
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }
}
