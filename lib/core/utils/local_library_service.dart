import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:journexa/features/research/data/models/publication.dart';

/// Persists the user's bookmarked and recently-viewed publications on-device
/// (SharedPreferences) so Home can show them without a network call.
class LocalLibraryService {
  const LocalLibraryService();

  static const _bookmarksKey = 'library_bookmarks_v1';
  static const _recentKey = 'library_recent_v1';
  static const _maxRecent = 20;

  Future<List<Publication>> loadBookmarks() => _loadList(_bookmarksKey);

  Future<List<Publication>> loadRecent() => _loadList(_recentKey);

  Future<void> saveBookmarks(List<Publication> bookmarks) =>
      _saveList(_bookmarksKey, bookmarks);

  Future<void> saveRecent(List<Publication> recent) =>
      _saveList(_recentKey, recent.take(_maxRecent).toList());

  Future<List<Publication>> _loadList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Publication.fromStorageMap)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveList(String key, List<Publication> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((p) => p.toStorageMap()).toList());
    await prefs.setString(key, encoded);
  }
}
