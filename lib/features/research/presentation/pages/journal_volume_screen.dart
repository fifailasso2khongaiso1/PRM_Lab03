import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:journexa/core/theme/app_colors.dart';
import 'package:journexa/core/widgets/app_bar_brand_title.dart';
import 'package:journexa/core/widgets/metric_tile.dart';
import 'package:journexa/features/research/data/models/publication.dart';
import 'package:journexa/features/research/domain/usecases/analytics_calculator.dart';
import '../widgets/notification_bell.dart';
import '../widgets/publication_card.dart';
import 'publication_detail_screen.dart';

/// Lists every loaded publication in one volume of a journal — reached by
/// tapping a volume row on Journal Detail.
class JournalVolumeScreen extends StatelessWidget {
  const JournalVolumeScreen({
    required this.journalName,
    required this.volumeLabel,
    required this.publications,
    super.key,
  });

  final String journalName;
  final String volumeLabel;
  final List<Publication> publications;

  static const _color = AppColors.seriesVenues;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.decimalPattern();
    final totalCit = AnalyticsCalculator.totalCitations(publications);
    final avgCit = publications.isEmpty ? 0.0 : totalCit / publications.length;
    final issues = publications
        .map((p) => p.issue)
        .whereType<String>()
        .where((i) => i.trim().isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    return Scaffold(
      appBar: AppBar(
        title: const AppBarBrandTitle('Volume Details'),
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
                        const Icon(Icons.collections_bookmark_outlined,
                            color: Colors.white, size: 22),
                        const SizedBox(height: 8),
                        Text(
                          volumeLabel,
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
                          journalName,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.8)),
                        ),
                        if (issues.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: issues
                                .map((i) => Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.15),
                                        borderRadius:
                                            BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        'Issue $i',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(builder: (context, constraints) {
                    final aspect = (constraints.maxWidth - 2 * 10) / 3 / 100.0;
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
                          value: fmt.format(publications.length),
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
                      ],
                    );
                  }),
                  const SizedBox(height: 18),
                  Text(
                    'Publications (${publications.length})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                  ),
                  const SizedBox(height: 10),
                  ...publications.map((p) => Padding(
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
