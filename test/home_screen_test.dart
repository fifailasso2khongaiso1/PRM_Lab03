import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:journexa/features/research/data/models/publication.dart';
import 'package:journexa/features/research/presentation/pages/home_screen.dart';
import 'package:journexa/features/research/presentation/viewmodels/library_viewmodel.dart';
import 'package:journexa/features/research/presentation/viewmodels/notifications_viewmodel.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Publication _samplePublication({String id = 'W1', String title = 'Sample'}) {
  return Publication(
    id: id,
    title: title,
    citedByCount: 12,
    authors: const ['A. Author'],
    keywords: const [],
    institutions: const [],
    countries: const [],
    citationsByYear: const [],
    publicationYear: 2024,
    journalName: 'Journal X',
  );
}

void main() {
  setUpAll(() {
    // Tests have no network; render with fallback fonts instead of fetching.
    GoogleFonts.config.allowRuntimeFetching = false;
    dotenv.testLoad();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Home shows an empty-library state when there is no activity '
      'yet', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final library = LibraryViewModel();
    await library.init();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: library),
          ChangeNotifierProvider(create: (_) => NotificationsViewModel()),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Your library is empty'), findsOneWidget);
    // Search moved to Journals — Home no longer has a search field.
    expect(find.byKey(const Key('topicSearchField')), findsNothing);
  });

  testWidgets('Home lists bookmarked and recently-viewed publications',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final library = LibraryViewModel();
    await library.init();
    await library.toggleBookmark(_samplePublication(id: 'W1', title: 'Bookmarked paper'));
    await library.recordView(_samplePublication(id: 'W2', title: 'Recently opened paper'));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: library),
          ChangeNotifierProvider(create: (_) => NotificationsViewModel()),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Bookmarked paper'), findsOneWidget);
    expect(find.text('Recently opened paper'), findsOneWidget);
  });
}
