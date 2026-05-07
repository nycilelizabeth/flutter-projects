// lib/core/services/local_blacklist_service.dart
//
// Stores blacklisted attendee IDs locally in SharedPreferences.
// Since the server's action.php doesn't support blacklist, we manage it
// fully on-device. The blacklist persists across app restarts.

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalBlacklistService {
  static const _key = 'local_blacklist_ids';

  /// Returns the full set of locally-blacklisted attendee IDs.
  static Future<Set<int>> getBlacklisted() async {
    final prefs = await SharedPreferences.getInstance();
    final raw   = prefs.getString(_key);
    if (raw == null) return {};
    final list  = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => e as int).toSet();
  }

  /// Adds [id] to the local blacklist.
  static Future<void> blacklist(int id) async {
    final set = await getBlacklisted();
    set.add(id);
    await _save(set);
  }

  /// Removes [id] from the local blacklist.
  static Future<void> unblock(int id) async {
    final set = await getBlacklisted();
    set.remove(id);
    await _save(set);
  }

  /// Returns true if [id] is locally blacklisted.
  static Future<bool> isBlacklisted(int id) async {
    final set = await getBlacklisted();
    return set.contains(id);
  }

  static Future<void> _save(Set<int> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(ids.toList()));
  }
}