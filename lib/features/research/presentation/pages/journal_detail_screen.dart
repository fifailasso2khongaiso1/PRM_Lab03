import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:journexa/core/theme/app_colors.dart';
import 'package:journexa/core/widgets/app_bar_brand_title.dart';
import 'package:journexa/core/widgets/metric_tile.dart';
import 'package:journexa/core/widgets/section_card.dart';
import 'package:journexa/features/research/data/models/publication.dart';
import 'package:journexa/features/research/domain/usecases/analytics_calculator.dart';
import '../viewmodels/research_viewmodel.dart';
import '../widgets/notification_bell.dart';
import '../widgets/publication_card.dart';
import '../widgets/rank_row.dart';
import '../widgets/trend_chart.dart';
import 'journal_volume_screen.dart';
import 'keyword_detail_screen.dart';
import 'publication_detail_screen.dart';

/// One volume's papers, grouped from a journal's already-loaded
/// publications (no extra OpenAlex calls — volume/issue come from the
/// Work's `biblio` metadata, already parsed onto [Publication]).
class _VolumeGroup {
  const _VolumeGroup(this.label, this.publications);

  final String label;
  final List<Publication> publications;
}

List<_VolumeGroup> _groupByVolume(List<Publication> pubs) {
  final groups = <String, List<Publication>>{};
  for (final p in pubs) {
    final key = (p.volume?.trim().isNotEmpty ?? false)
        ? p.volume!.trim()
        : 'Unknown volume';
    groups.putIfAbsent(key, () => []).add(p);
  }

  final entries = groups.entries.toList()
    ..sort((a, b) {
      if (a.key == 'Unknown volume') return 1;
      if (b.key == 'Unknown volume') return -1;
      final na = num.tryParse(a.key);
      final nb = num.tryParse(b.key);
      if (na != null && nb != null) return nb.compareTo(na);
      return b.key.compareTo(a.key);
    });

  return entries
      .map((e) => _VolumeGroup(
            e.key == 'Unknown volume' ? e.key : 'Volume ${e.key}',
            e.value,
          ))
      .toList();
}

/// Journal Detail (spec 4.5): stats and related publications for one venue
/// within the loaded topic.
class JournalDetailScreen extends StatelessWidget {
  const JournalDetailScreen({required this.journalName, super.key});

  final String journalName;

  static const _color = AppColors.seriesVenues;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ResearchViewModel>();
    final pubs = vm.filteredPublications
        .where((p) => p.journalName == journalName)
        .toList()
      ..sort((a, b) => b.citedByCount.compareTo(a.citedByCount));

    final totalCit = AnalyticsCalculator.totalCitations(pubs);
    final avgCit = pubs.isEmpty ? 0.0 : totalCit / pubs.length;
    final trends = AnalyticsCalculator.publicationTrends(pubs);
    final fmt = NumberFormat.decimalPattern();
    final keywords = AnalyticsCalculator.topKeywords(pubs).take(12).toList();
    final volumes = _groupByVolume(pubs);
    final mostRecentYear = pubs
        .map((p) => p.publicationYear)
        .whereType<int>()
        .fold<int?>(null, (max, y) => max == null || y > max ? y : max);

    return Scaffold(
      appBar: AppBar(
        title: const AppBarBrandTitle('Journal Details'),
        actions: const [NotificationBell(), SizedBox(width: 4)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Header ────────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primaryDark, AppColors.primary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.menu_book_outlined,
                            color: Colors.white, size: 22),
                        const SizedBox(height: 8),
                        Text(
                          journalName,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Within topic "${vm.keyword}"',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color:
                                      Colors.white.withValues(alpha: 0.8)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // ── KPIs (spec 4.5) ───────────────────────────────────
                  LayoutBuilder(builder: (context, constraints) {
                    final aspect =
                        (constraints.maxWidth - 2 * 10) / 3 / 100.0;
                    return GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: aspect,
                      children: [
                        MetricTile(
                          icon: Icons.article_outlined,
                          label: 'Publications',
                          value: fmt.format(pubs.length),
                          subtitle: 'in loaded results',
                          iconColor: _color,
                        ),
                        MetricTile(
                          icon: Icons.format_quote,
                          label: 'Total citations',
                          value: NumberFormat.compact().format(totalCit),
                          iconColor: _color,
                        ),
                        MetricTile(
                          icon: Icons.calculate_outlined,
                          label: 'Avg citations',
                          value: avgCit.toStringAsFixed(1),
                          subtitle: 'per publication',
                          iconColor: _color,
                        ),
                        MetricTile(
                          icon: Icons.event_available_outlined,
                          label: 'Most recent',
                          value: mostRecentYear?.toString() ?? 'N/A',
                          subtitle: 'latest publication year',
                          iconColor: _color,
                        ),
                        MetricTile(
                          icon: Icons.collections_bookmark_outlined,
                          label: 'Volumes',
                          value: '${volumes.length}',
                          subtitle: 'publication rounds',
                          iconColor: _color,
                        ),
                        MetricTile(
                          icon: Icons.label_outline,
                          label: 'Keywords',
                          value: '${keywords.length}',
                          subtitle: 'topics covered',
                          iconColor: _color,
                        ),
                      ],
                    );
                  }),
                  if (trends.length >= 2) ...[
                    const SizedBox(height: 14),
                    SectionCard(
                      icon: Icons.show_chart,
                      iconColor: _color,
                      title: 'Publication Activity',
                      subtitle: 'Papers from this venue per year',
                      child: SizedBox(
                        height: 200,
                        child: TrendChart(
                          points: trends,
                          color: _color,
                          unit: 'papers',
                        ),
                      ),
                    ),
                  ],
                  if (keywords.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    SectionCard(
                      icon: Icons.label_outline,
                      iconColor: AppColors.seriesAuthors,
                      title: 'Journal Keywords',
                      subtitle: 'Topics covered by this venue — tap to explore',
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: keywords
                            .map((k) => _KeywordChip(
                                  label: k.name,
                                  count: k.count,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          KeywordDetailScreen(keyword: k.name),
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    ),
                  ],
                  if (volumes.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    SectionCard(
                      icon: Icons.collections_bookmark_outlined,
                      iconColor: _color,
                      title: 'Volumes',
                      subtitle: 'Publication rounds — tap to see its papers',
                      child: Column(
                        children: volumes.asMap().entries.map((e) {
                          final group = e.value;
                          return RankRow(
                            rank: e.key + 1,
                            name: group.label,
                            count: group.publications.length,
                            total: pubs.length,
                            color: _color,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => JournalVolumeScreen(
                                  journalName: journalName,
                                  volumeLabel: group.label,
                                  publications: group.publications,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    'Related Publications (${pubs.length})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                  ),
                  const SizedBox(height: 10),
                  ...pubs.map((p) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: PublicationCard(
                          publication: p,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  PublicationDetailScreen(publication: p),
                            ),
                          ),
                        ),
                      )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KeywordChip extends StatelessWidget {
  const _KeywordChip({
    required this.label,
    required this.count,
    required this.onTap,
  });

  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const color = AppColors.seriesAuthors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.18)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(width: 4),
              Text(
                '$count',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color.withValues(alpha: 0.7),
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
