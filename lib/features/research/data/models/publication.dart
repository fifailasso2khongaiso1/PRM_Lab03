import 'package:journexa/core/utils/abstract_parser.dart';
import 'year_count.dart';

class Publication {
  const Publication({
    required this.id,
    required this.title,
    required this.citedByCount,
    required this.authors,
    required this.keywords,
    required this.institutions,
    required this.countries,
    required this.citationsByYear,
    this.doi,
    this.publicationYear,
    this.journalName,
    this.abstractText,
    this.workType,
    this.volume,
    this.issue,
    this.pdfUrl,
  });

  final String id;
  final String? doi;
  final String title;
  final int? publicationYear;
  final int citedByCount;
  final List<String> authors;
  final String? journalName;
  final String? abstractText;
  final String? workType;
  final String? volume;
  final String? issue;

  /// Direct link to a free full-text PDF, when OpenAlex has one on record.
  /// Only set for open-access works — most publications won't have one.
  final String? pdfUrl;

  // enriched fields
  final List<String> keywords;
  final List<String> institutions;
  final List<String> countries;
  final List<YearCount> citationsByYear;

  factory Publication.fromJson(Map<String, dynamic> json) {
    final authorships = json['authorships'];

    // ── Authors ──────────────────────────────────────────────────────────────
    final authors = authorships is List
        ? authorships
            .whereType<Map<String, dynamic>>()
            .map((item) => item['author'])
            .whereType<Map<String, dynamic>>()
            .map((a) => a['display_name'])
            .whereType<String>()
            .where((name) => name.trim().isNotEmpty)
            .toSet()
            .toList()
        : <String>[];

    // ── Institutions from authorships ─────────────────────────────────────────
    final institutions = authorships is List
        ? authorships
            .whereType<Map<String, dynamic>>()
            .expand((a) {
              final insts = a['institutions'];
              if (insts is! List) return <String>[];
              return insts
                  .whereType<Map<String, dynamic>>()
                  .map((i) => i['display_name'])
                  .whereType<String>()
                  .where((n) => n.trim().isNotEmpty);
            })
            .toSet()
            .toList()
        : <String>[];

    // ── Countries from authorships ────────────────────────────────────────────
    final countries = authorships is List
        ? authorships
            .whereType<Map<String, dynamic>>()
            .expand((a) {
              final cs = a['countries'];
              if (cs is! List) return <String>[];
              return cs.whereType<String>();
            })
            .toSet()
            .toList()
        : <String>[];

    // ── Keywords from concepts ────────────────────────────────────────────────
    final concepts = json['concepts'];
    final keywords = concepts is List
        ? concepts
            .whereType<Map<String, dynamic>>()
            .where((c) {
              final level = c['level'];
              final score = c['score'];
              return (level is int && level >= 1) &&
                  (score is num && score >= 0.2);
            })
            .map((c) => c['display_name'])
            .whereType<String>()
            .where((n) => n.trim().isNotEmpty)
            .toList()
        : <String>[];

    // ── Citations by year ─────────────────────────────────────────────────────
    final cby = json['counts_by_year'];
    final citationsByYear = cby is List
        ? cby
            .whereType<Map<String, dynamic>>()
            .where((yc) {
              final y = yc['year'];
              final c = yc['cited_by_count'];
              return y is int && c is int && c > 0;
            })
            .map((yc) => YearCount(
                  year: yc['year'] as int,
                  citedByCount: yc['cited_by_count'] as int,
                ))
            .toList()
        : <YearCount>[];

    return Publication(
      id: _stringValue(json['id']) ?? '',
      doi: _stringValue(json['doi']),
      title: _stringValue(json['display_name']) ??
          _stringValue(json['title']) ??
          'Untitled publication',
      publicationYear: _intValue(json['publication_year']),
      citedByCount: _intValue(json['cited_by_count']) ?? 0,
      workType: _stringValue(json['type']),
      authors: authors,
      institutions: institutions,
      countries: countries,
      keywords: keywords,
      citationsByYear: citationsByYear,
      journalName: _extractJournalName(json),
      abstractText: parseAbstractInvertedIndex(json['abstract_inverted_index']),
      volume: _biblioValue(json, 'volume'),
      issue: _biblioValue(json, 'issue'),
      pdfUrl: _extractPdfUrl(json),
    );
  }

  static String? _biblioValue(Map<String, dynamic> json, String key) {
    final biblio = json['biblio'];
    if (biblio is Map<String, dynamic>) {
      return _stringValue(biblio[key]);
    }
    return null;
  }

  /// Prefers the best known open-access copy, falling back to the primary
  /// location's PDF, then the general open-access URL (which is sometimes
  /// a landing page rather than a direct PDF, but still the best link
  /// OpenAlex has for a free copy).
  static String? _extractPdfUrl(Map<String, dynamic> json) {
    final bestOa = json['best_oa_location'];
    if (bestOa is Map<String, dynamic>) {
      final url = _stringValue(bestOa['pdf_url']);
      if (url != null) return url;
    }
    final primaryLocation = json['primary_location'];
    if (primaryLocation is Map<String, dynamic>) {
      final url = _stringValue(primaryLocation['pdf_url']);
      if (url != null) return url;
    }
    final openAccess = json['open_access'];
    if (openAccess is Map<String, dynamic>) {
      return _stringValue(openAccess['oa_url']);
    }
    return null;
  }

  /// Serializes just the fields needed to render a [Publication] again
  /// without re-fetching from OpenAlex — used for local bookmark/recently
  /// viewed persistence (distinct from [fromJson], which parses the raw
  /// OpenAlex Work shape).
  Map<String, dynamic> toStorageMap() => {
        'id': id,
        'doi': doi,
        'title': title,
        'publicationYear': publicationYear,
        'citedByCount': citedByCount,
        'authors': authors,
        'journalName': journalName,
        'abstractText': abstractText,
        'workType': workType,
        'volume': volume,
        'issue': issue,
        'pdfUrl': pdfUrl,
        'keywords': keywords,
        'institutions': institutions,
        'countries': countries,
      };

  factory Publication.fromStorageMap(Map<String, dynamic> map) => Publication(
        id: map['id'] as String? ?? '',
        doi: map['doi'] as String?,
        title: map['title'] as String? ?? 'Untitled publication',
        publicationYear: map['publicationYear'] as int?,
        citedByCount: map['citedByCount'] as int? ?? 0,
        authors: (map['authors'] as List?)?.cast<String>() ?? const [],
        journalName: map['journalName'] as String?,
        abstractText: map['abstractText'] as String?,
        workType: map['workType'] as String?,
        volume: map['volume'] as String?,
        issue: map['issue'] as String?,
        pdfUrl: map['pdfUrl'] as String?,
        keywords: (map['keywords'] as List?)?.cast<String>() ?? const [],
        institutions: (map['institutions'] as List?)?.cast<String>() ?? const [],
        countries: (map['countries'] as List?)?.cast<String>() ?? const [],
        citationsByYear: const [],
      );

  static String? _extractJournalName(Map<String, dynamic> json) {
    final primaryLocation = json['primary_location'];
    if (primaryLocation is Map<String, dynamic>) {
      final source = primaryLocation['source'];
      if (source is Map<String, dynamic>) {
        final name = _stringValue(source['display_name']);
        if (name != null) return name;
      }
    }
    final hostVenue = json['host_venue'];
    if (hostVenue is Map<String, dynamic>) {
      return _stringValue(hostVenue['display_name']);
    }
    return null;
  }

  static String? _stringValue(Object? value) {
    if (value is! String) return null;
    final stripped = value.replaceAll(RegExp(r'<[^>]*>'), '').trim();
    return stripped.isNotEmpty ? stripped : null;
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
