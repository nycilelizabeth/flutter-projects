import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'dart:async';
import '../models/home_response.dart';

class ApiService {
  static const String baseUrl = 'https://api.bookbrahmalitfest.in';

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      headers: {
        'Accept': 'application/json',
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
      },
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  HomeResponse? _lastSuccessfulResponse;
  DateTime? _lastFetchTime;
  bool _isFetching = false;

  // 👈 REAL-TIME: 30 second polling
  Timer? _pollTimer;
  final StreamController<HomeResponse> _dataStream = StreamController<HomeResponse>.broadcast();

  Stream<HomeResponse> get dataStream => _dataStream.stream;

  /// Start 30-second real-time polling
  void startRealTimePolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (timer) async {
      await _silentPoll();
    });
  }

  /// Stop polling
  void stopPolling() {
    _pollTimer?.cancel();
  }

  /// Silent background polling (compares data)
  Future<void> _silentPoll() async {
    if (_isFetching) return;
    
    try {
      _isFetching = true;
      final response = await _dio.get(
        '/app/home.php',
        queryParameters: {
          'festival': 'BBLF2026',
          '_ts': DateTime.now().millisecondsSinceEpoch,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final newData = HomeResponse.fromJson(response.data as Map<String, dynamic>);
        
        // Only update if data CHANGED
        if (!_dataSameAsCached(newData)) {
          _lastSuccessfulResponse = newData;
          _lastFetchTime = DateTime.now();
          _dataStream.add(newData); // Notify UI
        }
      }
    } catch (e) {
      debugPrint('Polling error: $e');
    } finally {
      _isFetching = false;
    }
  }

  /// Smart data comparison
  bool _dataSameAsCached(HomeResponse newData) {
    if (_lastSuccessfulResponse == null) return false;

    // Compare announcements
    final newAnns = _getAnnouncements(newData);
    final oldAnns = _getAnnouncements(_lastSuccessfulResponse!);
    if (newAnns.length != oldAnns.length) return false;

    return true;
  }

  List<Map<String, dynamic>> _getAnnouncements(HomeResponse data) {
    final block = data.blocks.firstWhere(
      (b) => b.key == 'announcements',
      orElse: () => Block(key: '', data: {}),
    );
    return List<Map<String, dynamic>>.from(block.data['items'] ?? []);
  }

  /// Original methods
  Future<HomeResponse?> getHomeData({String festivalCode = 'BBLF2026'}) async {
    if (_isFetching) return _lastSuccessfulResponse;

    try {
      _isFetching = true;
      final response = await _dio.get(
        '/app/home.php',
        queryParameters: {
          'festival': festivalCode,
          '_ts': DateTime.now().millisecondsSinceEpoch,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        _lastSuccessfulResponse = HomeResponse.fromJson(response.data as Map<String, dynamic>);
        _lastFetchTime = DateTime.now();
        return _lastSuccessfulResponse;
      }
    } catch (e) {
      debugPrint('API Error: $e');
    } finally {
      _isFetching = false;
    }
    return _lastSuccessfulResponse;
  }

  Future<HomeResponse?> refreshHomeData({String festivalCode = 'BBLF2026'}) async {
    try {
      final response = await _dio.get(
        '/app/home.php',
        queryParameters: {
          'festival': festivalCode,
          '_refresh': true,
          '_ts': DateTime.now().millisecondsSinceEpoch,
        },
        options: Options(headers: {'Cache-Control': 'no-store'}),
      );

      if (response.statusCode == 200 && response.data != null) {
        _lastSuccessfulResponse = HomeResponse.fromJson(response.data as Map<String, dynamic>);
        _lastFetchTime = DateTime.now();
        return _lastSuccessfulResponse;
      }
    } catch (e) {
      debugPrint('Refresh API Error: $e');
    }
    return _lastSuccessfulResponse;
  }

  bool get isDataStale {
    if (_lastFetchTime == null) return true;
    return DateTime.now().difference(_lastFetchTime!).inSeconds > 90;
  }

  void dispose() {
    _pollTimer?.cancel();
    _dataStream.close();
  }
}
