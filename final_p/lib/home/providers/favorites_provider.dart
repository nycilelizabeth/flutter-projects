import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoriteSession {
  final int id;
  final String title;
  final String description;
  final String timeDisplay;
  final String venueName;
  final bool isLive;
  final String? streamUrl;
  final List<String> guestNames;

  const FavoriteSession({
    required this.id,
    required this.title,
    required this.description,
    required this.timeDisplay,
    required this.venueName,
    required this.isLive,
    this.streamUrl,
    required this.guestNames,
  });

  // Convert to JSON for storage
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'timeDisplay': timeDisplay,
        'venueName': venueName,
        'isLive': isLive,
        'streamUrl': streamUrl,
        'guestNames': guestNames,
      };

  // Restore from JSON
  factory FavoriteSession.fromJson(Map<String, dynamic> json) =>
      FavoriteSession(
        id: json['id'] as int,
        title: json['title']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        timeDisplay: json['timeDisplay']?.toString() ?? '',
        venueName: json['venueName']?.toString() ?? '',
        isLive: json['isLive'] as bool? ?? false,
        streamUrl: json['streamUrl']?.toString(),
        guestNames: List<String>.from(json['guestNames'] as List? ?? []),
      );
}

class FavoritesProvider extends ChangeNotifier {
  static const String _storageKey = 'bblf_favorites';

  final Map<int, FavoriteSession> _favorites = {};
  bool _isLoaded = false;

  FavoritesProvider() {
    _loadFromStorage();
  }

  bool get isLoaded => _isLoaded;

  bool isFavorited(int sessionId) => _favorites.containsKey(sessionId);

  List<FavoriteSession> get favorites => _favorites.values.toList();

  int get count => _favorites.length;

  // ── Load from SharedPreferences on startup ──
  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonString = prefs.getString(_storageKey);
      if (jsonString != null) {
        final List<dynamic> jsonList = jsonDecode(jsonString) as List<dynamic>;
        for (final item in jsonList) {
          final session =
              FavoriteSession.fromJson(item as Map<String, dynamic>);
          _favorites[session.id] = session;
        }
      }
    } catch (e) {
      debugPrint('Failed to load favorites: $e');
    }
    _isLoaded = true;
    notifyListeners();
  }

  // ── Save to SharedPreferences whenever favorites change ──
  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<Map<String, dynamic>> jsonList =
          _favorites.values.map((s) => s.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(jsonList));
    } catch (e) {
      debugPrint('Failed to save favorites: $e');
    }
  }

  // ── Toggle favorite — add if not saved, remove if saved ──
  Future<void> toggle(FavoriteSession session) async {
    if (_favorites.containsKey(session.id)) {
      _favorites.remove(session.id);
    } else {
      _favorites[session.id] = session;
    }
    notifyListeners();
    await _saveToStorage();
  }

  // ── Remove a specific favorite ──
  Future<void> remove(int sessionId) async {
    _favorites.remove(sessionId);
    notifyListeners();
    await _saveToStorage();
  }
}