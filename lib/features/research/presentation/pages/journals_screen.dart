import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:journexa/core/firebase/analytics_service.dart';
import 'package:journexa/core/firebase/remote_config_service.dart';
import 'package:journexa/core/theme/app_colors.dart';
import 'package:journexa/core/widgets/app_bar_brand_title.dart';
import 'package:journexa/core/widgets/empty_view.dart';
import 'package:journexa/core/widgets/error_view.dart';
import 'package:journexa/core/widgets/horizontal_bar_chart.dart';
import 'package:journexa/core/widgets/insight_note.dart';
import 'package:journexa/core/widgets/loading_view.dart';
import 'package:journexa/core/widgets/metric_tile.dart';
import 'package:journexa/core/widgets/section_card.dart';
import 'package:journexa/features/research/data/models/publication.dart';
import 'package:journexa/features/research/domain/usecases/analytics_calculator.dart';
import '../viewmodels/research_viewmodel.dart';
import '../widgets/filter_header.dart';
import '../widgets/notification_bell.dart';
import '../widgets/publication_card.dart';
import '../widgets/rank_row.dart';
import '../widgets/trend_chart.dart';
import 'journal_detail_screen.dart';
import 'publication_detail_screen.dart';
import 'rankings_screen.dart';

const _kQuickTopics = [
  'Artificial Intelligence',
  'Machine Learning',
  'Cybersecurity',
  'Blockchain',
  'Quantum Computing',
  'Bioinformatics',
];

/// Per-journal aggregate for the selected topic.
class JournalAgg {
  const JournalAgg({
    required this.name,
    required this.publicationCount,
    required this.totalCitations,
  });

  final String name;
  final int publicationCount;
  final int totalCitations;

  double get avgCitations =>
      publicationCount == 0 ? 0 : totalCitations / publicationCount;
}

List<JournalAgg> aggregateJournals(List<Publication> publications) {
  final counts = <String, int>{};
  final citations = <String, int>{};
  for (final p in publications) {
    final name = p.journalName;
    if (name == null) continue;
    counts[name] = (counts[name] ?? 0) + 1;
    citations[name] = (citations[name] ?? 0) + p.citedByCount;
  }
  final list = counts.entries
      .map((e) => JournalAgg(
            name: e.key,
            publicationCount: e.value,
            totalCitations: citations[e.key] ?? 0,
          ))
      .toList()
    ..sort((a, b) => b.publicationCount.compareTo(a.publicationCount));
  return list;
}

/// Journals tab: topic search (moved here from Home) plus the full research
/// dashboard (spec 4.2 content) followed by journal-level analysis (spec
/// 4.4) — ranking chart, publication/citation statistics per journal.
/// Tapping a journal opens Journal Detail; tapping a publication opens
/// Publication Detail.
class JournalsScreen extends StatefulWidget {
  const JournalsScreen({super.key});

  static const _color = AppColors.seriesVenues;

  @override
  State<JournalsScreen> createState() => _JournalsScreenState();
}

class _JournalsScreenState extends State<JournalsScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        TextEditingController(text: context.read<ResearchViewModel>().keyword);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String topic) async {
    _controller.text = topic;
    FocusScope.of(context).unfocus();
    await context.read<ResearchViewModel>().search(topic);
  }

  void _openPublication(Publication publication) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PublicationDetailScreen(publication: publication),
      ),
    );
  }

  void _openJournal(JournalAgg journal) {
    AnalyticsService.instance.logViewJournal(journal.name);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JournalDetailScreen(journalName: journal.name),
      ),
    );
  }

  void _openRankings() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const RankingsScreen(initialTab: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ResearchViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const AppBarBrandTitle('Journals'),
        actions: [
          IconButton(
            icon: const Icon(Icons.leaderboard_outlined),
            tooltip: 'Rankings',
            onPressed: _openRankings,
          ),
          const NotificationBell(),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: vm.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSearchField(vm),
                        const SizedBox(height: 10),
                        _buildQuickTopics(vm),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            ..._buildBody(context, vm),
            const SliverPadding(padding: EdgeInsets.only(bottom: 28)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField(ResearchViewModel vm) {
    return TextField(
      key: const Key('topicSearchField'),
      controller: _controller,
      textInputAction: TextInputAction.search,
      onSubmitted: _search,
      decoration: InputDecoration(
        hintText: 'Search a research topic…',
        prefixIcon: const Icon(Icons.manage_search),
        suffixIcon: IconButton(
          key: const Key('searchButton'),
          tooltip: 'Search',
          onPressed: vm.status == ResearchStatus.loading
              ? null
              : () => _search(_controller.text),
          icon: const Icon(Icons.search),
        ),
        isDense: true,
      ),
    );
  }

  Widget _buildQuickTopics(ResearchViewModel vm) {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _kQuickTopics.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final topic = _kQuickTopics[index];
          final isActive =
              vm.keyword == topic && vm.status == ResearchStatus.success;
          return GestureDetector(
            onTap: () => _search(topic),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : AppColors.primaryWash,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color:
                      isActive ? AppColors.primary : AppColors.primaryBorder,
                ),
              ),
              child: Text(
                topic,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: isActive ? Colors.white : AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildBody(BuildContext context, ResearchViewModel vm) {
    switch (vm.status) {
      case ResearchStatus.idle:
        return const [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyView(
              icon: Icons.travel_explore,
              title: 'Start with a topic',
              message:
                  'Search any research topic to build its live dashboard.',
            ),
          ),
        ];
      case ResearchStatus.loading:
        return const [
          SliverFillRemaining(
            hasScrollBody: false,
            child: LoadingView(message: 'Loading…'),
          ),
        ];
      case ResearchStatus.empty:
        return const [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyView(
              icon: Icons.search_off,
              title: 'No publications found',
              message: 'Try a broader topic or a different keyword.',
            ),
          ),
        ];
      case ResearchStatus.error:
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: ErrorView(
              message: vm.errorMessage ?? 'Something went wrong.',
              onRetry: () => _search(_controller.text),
            ),
          ),
        ];
      case ResearchStatus.success:
        return _buildDashboard(context, vm);
    }
  }

  // ── General dashboard (spec 4.2 content, relocated here) ────────────────

  List<Widget> _buildDashboard(BuildContext context, ResearchViewModel vm) {
    final fmt = NumberFormat.decimalPattern();
    final fmtCompact = NumberFormat.compact();
    final filtered = vm.filteredPublications;
    final summary = vm.summary;
    final maxJournals = context.watch<RemoteConfigService>().maxJournals;

    final byCount = [...vm.trends]..sort((a, b) => b.count.compareTo(a.count));
    final peakYear = byCount.isNotEmpty ? byCount.first : null;
    final topPaper = summary.mostInfluentialPaper;

    final journals = aggregateJournals(filtered);
    final shownJournals = journals.take(maxJournals).toList();
    final total = filtered.length;
    final top5Pct = total == 0
        ? 0.0
        : journals.take(5).fold(0, (s, j) => s + j.publicationCount) /
            total *
            100;

    final metrics = <Widget>[
      MetricTile(
        icon: Icons.article_outlined,
        label: 'Total publications',
        value: fmt.format(vm.totalWorksInRange),
        subtitle: vm.hasCorpusTrends
            ? 'analyzing top ${fmt.format(filtered.length)} by citations'
            : null,
        iconColor: AppColors.seriesPublications,
      ),
      MetricTile(
        icon: Icons.format_quote,
        label: 'Avg citations',
        value: summary.averageCitations.toStringAsFixed(1),
        subtitle: 'median: ${AnalyticsCalculator.medianCitations(filtered)}',
        iconColor: AppColors.seriesCitations,
      ),
      MetricTile(
        icon: Icons.calendar_month_outlined,
        label: 'Most active year',
        value: peakYear?.year.toString() ?? 'N/A',
        subtitle:
            peakYear != null ? '${fmt.format(peakYear.count)} papers' : null,
        iconColor: AppColors.seriesCountries,
      ),
      MetricTile(
        icon: Icons.person_outline,
        label: 'Top author',
        value: summary.topAuthor?.name ?? 'N/A',
        subtitle: summary.topAuthor != null
            ? '${summary.topAuthor!.publicationCount} papers'
            : null,
        iconColor: AppColors.seriesAuthors,
      ),
      MetricTile(
        icon: Icons.menu_book_outlined,
        label: 'Top journal',
        value: summary.topJournal?.name ?? 'N/A',
        subtitle: summary.topJournal != null
            ? '${summary.topJournal!.publicationCount} papers'
            : null,
        iconColor: AppColors.seriesVenues,
      ),
      MetricTile(
        icon: Icons.star_outline,
        label: 'Total citations',
        value: fmtCompact.format(AnalyticsCalculator.totalCitations(filtered)),
        subtitle: 'across loaded papers',
        iconColor: AppColors.seriesPapers,
      ),
    ];

    return [
      SliverToBoxAdapter(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final crossCount = w > 560 ? 3 : 2;
                  final aspect =
                      (w - (crossCount - 1) * 10) / crossCount / 100.0;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              vm.keyword,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryDark,
                                  ),
                            ),
                          ),
                          Text(
                            vm.resultsSummary(),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: AppColors.inkSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const FilterHeader(),
                      const SizedBox(height: 14),
                      GridView.count(
                        crossAxisCount: crossCount,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: aspect,
                        children: metrics,
                      ),
                      const SizedBox(height: 14),
                      SectionCard(
                        icon: Icons.show_chart,
                        iconColor: AppColors.seriesPublications,
                        title: 'Publication Trend',
                        subtitle: vm.hasCorpusTrends
                            ? 'Papers per year — all matching works on OpenAlex'
                            : 'Papers per year (loaded results)',
                        child: SizedBox(
                          height: 240,
                          child: TrendChart(points: vm.trends, unit: 'papers'),
                        ),
                      ),
                      if (topPaper != null) ...[
                        const SizedBox(height: 14),
                        SectionCard(
                          icon: Icons.workspace_premium_outlined,
                          iconColor: AppColors.seriesPapers,
                          title: 'Most Influential Publication',
                          subtitle: 'Highest citation count for this topic',
                          child: PublicationCard(
                            publication: topPaper,
                            onTap: () => _openPublication(topPaper),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      // ── Journal-level analysis (spec 4.4) ──────────────
                      if (journals.isNotEmpty) ...[
                        InsightNote(
                          icon: Icons.info_outline,
                          color: JournalsScreen._color,
                          text:
                              '"${journals.first.name}" leads with ${journals.first.publicationCount} papers. '
                              'Showing top $maxJournals venues (Remote Config).',
                        ),
                        const SizedBox(height: 14),
                      ],
                      LayoutBuilder(builder: (context, constraints) {
                        final aspect2 =
                            (constraints.maxWidth - 2 * 10) / 3 / 100.0;
                        return GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: aspect2,
                          children: [
                            MetricTile(
                              icon: Icons.menu_book_outlined,
                              label: 'Unique venues',
                              value: '${journals.length}',
                              subtitle: 'journals & conferences',
                              iconColor: JournalsScreen._color,
                            ),
                            MetricTile(
                              icon: Icons.hub_outlined,
                              label: 'Top-5 share',
                              value: '${top5Pct.toStringAsFixed(0)}%',
                              subtitle: 'of all publications',
                              iconColor: JournalsScreen._color,
                            ),
                            MetricTile(
                              icon: Icons.format_quote,
                              label: 'Most cited venue',
                              value: journals.isEmpty
                                  ? 'N/A'
                                  : ([...journals]..sort((a, b) => b
                                          .totalCitations
                                          .compareTo(a.totalCitations)))
                                      .first
                                      .name,
                              iconColor: JournalsScreen._color,
                            ),
                          ],
                        );
                      }),
                      const SizedBox(height: 14),
                      SectionCard(
                        icon: Icons.bar_chart,
                        iconColor: JournalsScreen._color,
                        title: 'Journal Contribution',
                        subtitle: 'Publications per venue (top $maxJournals)',
                        child: HorizontalBarChart(
                          items: shownJournals
                              .map((j) => BarItem(
                                  label: j.name, value: j.publicationCount))
                              .toList(),
                          color: JournalsScreen._color,
                          maxItems: maxJournals,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SectionCard(
                        icon: Icons.format_list_numbered,
                        iconColor: JournalsScreen._color,
                        title: 'Citation Statistics by Journal',
                        subtitle: 'Tap a journal for details',
                        child: Column(
                          children: shownJournals.asMap().entries.map((e) {
                            final j = e.value;
                            return RankRow(
                              rank: e.key + 1,
                              name: j.name,
                              count: j.publicationCount,
                              total: total,
                              color: JournalsScreen._color,
                              badge:
                                  '${fmtCompact.format(j.totalCitations)} cit · avg ${j.avgCitations.toStringAsFixed(0)}',
                              onTap: () => _openJournal(j),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Publications',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Sorted by citations — tap to view details.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.inkSecondary,
                            ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        sliver: SliverList.separated(
          itemCount: filtered.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final publication = filtered[index];
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: PublicationCard(
                  publication: publication,
                  onTap: () => _openPublication(publication),
                ),
              ),
            );
          },
        ),
      ),
      if (vm.hasMore || vm.isLoadingMore)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: vm.isLoadingMore
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : OutlinedButton.icon(
                      onPressed: vm.loadMore,
                      icon: const Icon(Icons.expand_more),
                      label: Text(
                        'Load more (${NumberFormat.decimalPattern().format(vm.publications.length)}'
                        ' of ${NumberFormat.decimalPattern().format(vm.totalCount)})',
                      ),
                    ),
            ),
          ),
        ),
    ];
  }
}
