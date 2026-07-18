import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:journexa/core/theme/app_colors.dart';
import 'package:journexa/core/widgets/app_bar_brand_title.dart';
import 'package:journexa/core/widgets/empty_view.dart';
import 'package:journexa/core/widgets/section_card.dart';
import 'package:journexa/features/research/data/models/publication.dart';
import '../viewmodels/library_viewmodel.dart';
import '../widgets/notification_bell.dart';
import '../widgets/publication_card.dart';
import 'publication_detail_screen.dart';

/// Home: the user's personal library — recently viewed publications and
/// bookmarks. Topic search now lives on the Journals tab.
class HomeScreen extends StatelessWidget {
  const HomeScreen({this.onGoToJournals, super.key});

  /// Jumps to the Journals tab so the user can search a topic.
  final VoidCallback? onGoToJournals;

  void _openDetail(BuildContext context, Publication publication) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PublicationDetailScreen(publication: publication),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const AppBarBrandTitle('Journexa'),
        actions: const [NotificationBell(), SizedBox(width: 4)],
      ),
      body: library.recentlyViewed.isEmpty && library.bookmarks.isEmpty
          ? EmptyView(
              icon: Icons.local_library_outlined,
              title: 'Your library is empty',
              message:
                  'Search a topic on Journals, then bookmark or open papers '
                  'to see them here.',
              actionLabel: onGoToJournals != null ? 'Search a topic' : null,
              onAction: onGoToJournals,
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionCard(
                          icon: Icons.bookmark_outline,
                          iconColor: AppColors.accent,
                          title: 'Bookmarks (${library.bookmarks.length})',
                          subtitle: 'Publications you saved for later',
                          child: library.bookmarks.isEmpty
                              ? const _InlineEmpty(
                                  'No bookmarks yet — tap the bookmark icon '
                                  'on a publication to save it here.')
                              : Column(
                                  children: library.bookmarks
                                      .map((p) => Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 8),
                                            child: PublicationCard(
                                              publication: p,
                                              onTap: () =>
                                                  _openDetail(context, p),
                                            ),
                                          ))
                                      .toList(),
                                ),
                        ),
                        const SizedBox(height: 14),
                        SectionCard(
                          icon: Icons.history,
                          iconColor: AppColors.seriesAuthors,
                          title: 'Recently Viewed (${library.recentlyViewed.length})',
                          subtitle: 'Publications you opened recently',
                          child: library.recentlyViewed.isEmpty
                              ? const _InlineEmpty(
                                  'No recently viewed papers yet.')
                              : Column(
                                  children: library.recentlyViewed
                                      .map((p) => Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 8),
                                            child: PublicationCard(
                                              publication: p,
                                              onTap: () =>
                                                  _openDetail(context, p),
                                            ),
                                          ))
                                      .toList(),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        message,
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: AppColors.inkSecondary, height: 1.5),
      ),
    );
  }
}
