import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/anime_models.dart';

class ShoanimeStorage {
  static const _keyBaseUrl = 'shoanime_backend_url';
  static const _keyWatchlist = 'shoanime_watchlist';
  static const _keyHistory = 'shoanime_history';

  // 10.0.2.2 reaches host localhost from Android Emulator.
  static const defaultBackendUrl = 'http://10.0.2.2:4000';

  final SharedPreferences _prefs;

  ShoanimeStorage(this._prefs);

  static Future<ShoanimeStorage> init() async {
    final prefs = await SharedPreferences.getInstance();
    return ShoanimeStorage(prefs);
  }

  String getBackendUrl() {
    return _prefs.getString(_keyBaseUrl) ?? defaultBackendUrl;
  }

  Future<void> setBackendUrl(String url) async {
    await _prefs.setString(_keyBaseUrl, url.trim());
  }

  List<AnimeSummary> getWatchlist() {
    final raw = _prefs.getString(_keyWatchlist);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(AnimeSummary.fromJson)
        .toList();
  }

  bool isInWatchlist(String animeId) {
    return getWatchlist().any((item) => item.id == animeId);
  }

  Future<bool> toggleWatchlist(AnimeSummary anime) async {
    final list = getWatchlist();
    final idx = list.indexWhere((item) => item.id == anime.id);
    bool added;
    if (idx >= 0) {
      list.removeAt(idx);
      added = false;
    } else {
      list.insert(0, anime);
      added = true;
    }
    await _prefs.setString(
      _keyWatchlist,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
    return added;
  }

  List<WatchHistoryItem> getHistory() {
    final raw = _prefs.getString(_keyHistory);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    final items = decoded
        .whereType<Map<String, dynamic>>()
        .map(WatchHistoryItem.fromJson)
        .toList();
    items.sort((a, b) => b.updatedAtMillis.compareTo(a.updatedAtMillis));
    return items;
  }

  WatchHistoryItem? getHistoryForAnime(String animeId) {
    for (final item in getHistory()) {
      if (item.animeId == animeId) return item;
    }
    return null;
  }

  Future<void> upsertHistory(WatchHistoryItem entry) async {
    final list = getHistory();
    list.removeWhere((item) => item.animeId == entry.animeId);
    list.insert(0, entry);
    if (list.length > 50) {
      list.removeRange(50, list.length);
    }
    await _prefs.setString(
      _keyHistory,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearHistory() async {
    await _prefs.remove(_keyHistory);
  }
}
