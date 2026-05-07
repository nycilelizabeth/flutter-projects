// lib/core/services/local_alert_service.dart
//
// Stores alerts locally in SharedPreferences.
// SUPER_ADMIN / ADMIN create alerts — saved with their userId + role so only
// the creator can edit/delete their own alert.
//
// VISIBILITY:
//   • SUPER_ADMIN alert  → seen by ADMIN + all VOLUNTEER roles
//   • ADMIN alert        → seen by SUPER_ADMIN + all VOLUNTEER roles
//
// READ TRACKING: separate read-ID sets per viewer role (volunteer / admin /
// super_admin) so each role tracks its own "unread" count independently.

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalAlert {
  final String id;              // unique ID (timestamp-based)
  final String message;
  final String type;            // 'info' | 'urgent'
  final String createdAt;       // ISO string
  final String createdByUserId; // userId of the creator
  final String createdByRole;   // 'SUPER_ADMIN' | 'ADMIN'

  LocalAlert({
    required this.id,
    required this.message,
    required this.type,
    required this.createdAt,
    required this.createdByUserId,
    required this.createdByRole,
  });

  bool get isUrgent      => type == 'urgent';
  bool get bySuperAdmin  => createdByRole == 'SUPER_ADMIN';
  bool get byAdmin       => createdByRole == 'ADMIN';

  Map<String, dynamic> toJson() => {
    'id':                 id,
    'message':            message,
    'type':               type,
    'created_at':         createdAt,
    'created_by_user_id': createdByUserId,
    'created_by_role':    createdByRole,
  };

  factory LocalAlert.fromJson(Map<String, dynamic> j) => LocalAlert(
    id:              j['id']?.toString()                  ?? '',
    message:         j['message']?.toString()             ?? '',
    type:            j['type']?.toString()                ?? 'info',
    createdAt:       j['created_at']?.toString()          ?? '',
    createdByUserId: j['created_by_user_id']?.toString()  ?? '',
    createdByRole:   j['created_by_role']?.toString()     ?? 'ADMIN',
  );
}

class LocalAlertService {
  static const _key     = 'local_alerts_v2';     // bumped — new fields added

  // Per-role read-ID keys ─────────────────────────────────────────────────────
  static const _readKeyVolunteer   = 'local_alerts_read_volunteer_v2';
  static const _readKeyAdmin       = 'local_alerts_read_admin_v2';
  static const _readKeySuperAdmin  = 'local_alerts_read_superadmin_v2';

  static String _readKeyFor(String viewerRole) {
    if (viewerRole == 'SUPER_ADMIN') return _readKeySuperAdmin;
    if (viewerRole == 'ADMIN')       return _readKeyAdmin;
    return _readKeyVolunteer;
  }

  // ── Read all ──────────────────────────────────────────────────────────────
  static Future<List<LocalAlert>> getAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw   = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => LocalAlert.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)); // newest first
    } catch (_) {
      return [];
    }
  }

  /// Alerts visible to a specific viewer role:
  ///   VOLUNTEER / ENTRY_*  → all alerts
  ///   ADMIN                → super-admin alerts + own alerts
  ///   SUPER_ADMIN          → admin alerts + own alerts
  static Future<List<LocalAlert>> getAlertsFor(String viewerRole) async {
    final all = await getAlerts();
    if (viewerRole.contains('VOLUNTEER')) return all;
    if (viewerRole == 'ADMIN') {
      // Admin sees: alerts from SUPER_ADMIN + alerts they created themselves
      // (own alerts shown for management — read-tracking not applied to own)
      return all.where((a) => a.bySuperAdmin || a.byAdmin).toList();
    }
    if (viewerRole == 'SUPER_ADMIN') {
      return all.where((a) => a.bySuperAdmin || a.byAdmin).toList();
    }
    return all;
  }

  // ── Read-tracking ─────────────────────────────────────────────────────────
  static Future<Set<String>> getReadIds(String viewerRole) async {
    final prefs = await SharedPreferences.getInstance();
    final raw   = prefs.getStringList(_readKeyFor(viewerRole));
    return raw?.toSet() ?? {};
  }

  static Future<void> markRead(String alertId, String viewerRole) async {
    final prefs = await SharedPreferences.getInstance();
    final ids   = await getReadIds(viewerRole);
    ids.add(alertId);
    await prefs.setStringList(_readKeyFor(viewerRole), ids.toList());
  }

  /// Unread alerts for a viewer = alerts visible to them that they haven't ack'd,
  /// EXCLUDING alerts they created themselves (no point counting your own).
  static Future<List<LocalAlert>> getUnreadAlertsFor(
      String viewerRole, String viewerUserId) async {
    final visible = await getAlertsFor(viewerRole);
    final readIds = await getReadIds(viewerRole);
    return visible
        .where((a) => !readIds.contains(a.id) && a.createdByUserId != viewerUserId)
        .toList();
  }

  // Convenience: just the count
  static Future<int> getUnreadCountFor(
      String viewerRole, String viewerUserId) async {
    final list = await getUnreadAlertsFor(viewerRole, viewerUserId);
    return list.length;
  }

  // ── Create ────────────────────────────────────────────────────────────────
  static Future<void> addAlert({
    required String message,
    required String type,
    required String createdByUserId,
    required String createdByRole,
  }) async {
    final alerts = await getAlerts();
    final now    = DateTime.now();
    alerts.insert(0, LocalAlert(
      id:              now.millisecondsSinceEpoch.toString(),
      message:         message,
      type:            type,
      createdAt:       now.toIso8601String(),
      createdByUserId: createdByUserId,
      createdByRole:   createdByRole,
    ));
    await _save(alerts);
  }

  // ── Update (only by creator) ──────────────────────────────────────────────
  static Future<bool> updateAlert({
    required String id,
    required String message,
    required String type,
    required String requestingUserId,
  }) async {
    final alerts = await getAlerts();
    final idx    = alerts.indexWhere((a) => a.id == id);
    if (idx == -1) return false;
    if (alerts[idx].createdByUserId != requestingUserId) return false; // not owner
    alerts[idx] = LocalAlert(
      id:              id,
      message:         message,
      type:            type,
      createdAt:       alerts[idx].createdAt,
      createdByUserId: alerts[idx].createdByUserId,
      createdByRole:   alerts[idx].createdByRole,
    );
    await _save(alerts);
    return true;
  }

  // ── Delete (only by creator) ──────────────────────────────────────────────
  static Future<bool> deleteAlert(String id, {String? requestingUserId}) async {
    final alerts = await getAlerts();
    final idx    = alerts.indexWhere((a) => a.id == id);
    if (idx == -1) return false;
    if (requestingUserId != null &&
        alerts[idx].createdByUserId != requestingUserId) return false; // not owner
    alerts.removeAt(idx);
    // Clean up all read-sets
    final prefs = await SharedPreferences.getInstance();
    for (final key in [_readKeyVolunteer, _readKeyAdmin, _readKeySuperAdmin]) {
      final raw = prefs.getStringList(key)?.toSet() ?? {};
      raw.remove(id);
      await prefs.setStringList(key, raw.toList());
    }
    await _save(alerts);
    return true;
  }

  // ── Persist ───────────────────────────────────────────────────────────────
  static Future<void> _save(List<LocalAlert> alerts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(alerts.map((a) => a.toJson()).toList()));
  }
}
