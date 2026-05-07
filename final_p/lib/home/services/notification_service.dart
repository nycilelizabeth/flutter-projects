// notification_service.dart
// Simplified notification service — no flutter_local_notifications needed.
// Announcements are tracked in memory and shown as in-app snackbars/banners.

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  // Singleton
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  // In-memory set of announcement titles already seen
  final Set<String> _seenTitles = {};

  // No-op initialize — kept so existing calls don't break
  Future<void> initialize() async {}

  // No-op showNotification — kept so existing calls don't break
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {}

  // Called from home_page.dart whenever announcements load.
  // Shows an in-app SnackBar for any new announcement not seen before.
  void checkAndNotify(List<dynamic> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final notificationsOn = prefs.getBool('bblf_notifications') ?? true;
      if (!notificationsOn) return;

      for (final item in items) {
        final title = item['title']?.toString() ??
            item['text']?.toString() ??
            '';
        if (title.isEmpty) continue;
        if (_seenTitles.contains(title)) continue;
        _seenTitles.add(title);

        // Show using the global snackbar messenger if available
        _pendingMessages.add(title);
      }
    } catch (_) {}
  }

  // Queue of messages waiting to be shown
  final List<String> _pendingMessages = [];

  // Call this from your widget after build to flush pending messages
  void flushPending(BuildContext context) {
    if (_pendingMessages.isEmpty) return;
    final msg = _pendingMessages.removeAt(0);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.notifications_rounded,
                color: Colors.white, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF7286FF),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(12),
      ),
    );
  }
}