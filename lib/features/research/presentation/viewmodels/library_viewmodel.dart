import 'package:flutter/foundation.dart';

import 'package:journexa/core/utils/local_library_service.dart';
import 'package:journexa/features/research/data/models/publication.dart';

/// Home's personal library: bookmarked publications and a recently-viewed
/// history, persisted on-device (SharedPreferences).
class LibraryViewModel extends ChangeNotifier {
  LibraryViewModel({LocalLibraryService? service})
      : _service = service ?? const LocalLibraryService();

  final LocalLibraryService _service;

  List<Publication> _bookmarks = const [];
  List<Publication> _recent = const [];
  bool _loaded = false;

  List<Publication> get bookmarks => _bookmarks;
  List<Publication> get recentlyViewed => _recent;
  bool get loaded => _loaded;

  Future<void> init() async {
    _bookmarks = await _service.loadBookmarks();
    _recent = await _service.loadRecent();
    _loaded = true;
    notifyListeners();
  }

  bool isBookmarked(String publicationId) =>
      _bookmarks.any((p) => p.id == publicationId);

  Future<void> toggleBookmark(Publication publication) async {
    final exists = isBookmarked(publication.id);
    _bookmarks = exists
        ? _bookmarks.where((p) => p.id != publication.id).toList()
        : [publication, ..._bookmarks];
    notifyListeners();
    await _service.saveBookmarks(_bookmarks);
  }

  Future<void> recordView(Publication publication) async {
    _recent = [
      publication,
      ..._recent.where((p) => p.id != publication.id),
    ];
    notifyListeners();
    await _service.saveRecent(_recent);
  }
}
