import 'package:digital_wardrobe_app/core/providers/app_providers.dart';
import 'package:digital_wardrobe_app/data/models/family_member.dart';
import 'package:digital_wardrobe_app/data/models/garment.dart';
import 'package:digital_wardrobe_app/data/models/outfit.dart';
import 'package:digital_wardrobe_app/data/models/wear_log.dart';
import 'package:digital_wardrobe_app/data/repositories/outfit_repository.dart';
import 'package:digital_wardrobe_app/features/calendar/screens/calendar_screen.dart';
import 'package:digital_wardrobe_app/features/outfits/screens/outfit_builder_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeOutfitRepository implements OutfitRepository {
  final List<Outfit> stored = <Outfit>[];

  @override
  Future<List<Outfit>> fetchOutfits({required String memberId}) async {
    return List<Outfit>.from(stored);
  }

  @override
  Future<Outfit> saveOutfit({
    required String memberId,
    required String name,
    required List<String> garmentIds,
    String? occasion,
    String? coverPhotoUrl,
  }) async {
    final Outfit created = Outfit(
      id: 'created-${stored.length + 1}',
      memberId: memberId,
      name: name,
      garmentIds: garmentIds,
      occasion: occasion,
      coverPhotoUrl: coverPhotoUrl,
    );
    stored.add(created);
    return created;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const Size _phoneSurface = Size(390, 844);
const Size _compactSurface = Size(360, 640);

GoRouter _router() {
  return GoRouter(
    initialLocation: '/',
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) =>
            const CalendarScreen(),
      ),
      GoRoute(
        path: '/outfits/:id',
        builder: (BuildContext context, GoRouterState state) =>
            Scaffold(body: Text('OUTFIT:${state.pathParameters['id']}')),
      ),
    ],
  );
}

Future<void> _pumpCalendar(
  WidgetTester tester, {
  Size surfaceSize = _phoneSurface,
  List<WearLog> monthLogs = const <WearLog>[],
  List<Outfit> outfits = const <Outfit>[],
  List<Garment> garments = const <Garment>[],
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        calendarMonthProvider.overrideWith(
          (Ref ref, DateTime month) async => monthLogs,
        ),
        selectedDayWearHistoryProvider.overrideWith(
          (Ref ref) async => monthLogs,
        ),
        garmentsProvider.overrideWith((Ref ref) async => garments),
        outfitsProvider.overrideWith((Ref ref) async => outfits),
      ],
      child: MaterialApp.router(routerConfig: _router()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'shows only + FAB when no date is selected and hides it when a date is selected',
    (WidgetTester tester) async {
      await _pumpCalendar(tester);

      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.text('Plan outfit for this date'), findsNothing);

      // Navigate to next month so every day in the grid is a future date.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();

      await tester.tap(find.text('10'));
      await tester.pumpAndSettle();

      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text('Plan outfit for this date'), findsOneWidget);
    },
  );

  testWidgets('month navigation clears the selected day and restores + FAB', (
    WidgetTester tester,
  ) async {
    await _pumpCalendar(tester);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();

    await tester.tap(find.text('10'));
    await tester.pumpAndSettle();
    expect(find.text('Plan outfit for this date'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();

    expect(find.text('Plan outfit for this date'), findsNothing);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets(
    'past date hides plan button and shows empty state with Log past wear',
    (WidgetTester tester) async {
      await _pumpCalendar(tester);

      // Previous month guarantees all days are < today.
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();

      await tester.tap(find.text('5'));
      await tester.pumpAndSettle();

      expect(find.text('Plan outfit for this date'), findsNothing);
      expect(find.text('No outfit recorded for this date'), findsOneWidget);
      expect(find.text('Log past wear'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
    },
  );

  testWidgets('past date displays logged worn outfit when present', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime.now();
    final DateTime prevMonth = DateTime(now.year, now.month - 1, 5);
    const Outfit outfit = Outfit(
      id: 'outfit-1',
      memberId: 'member-1',
      name: 'Denim Classic',
      garmentIds: <String>['g1', 'g2'],
    );
    final List<WearLog> logs = <WearLog>[
      WearLog(
        id: 'log-1',
        memberId: 'member-1',
        garmentId: 'g1',
        outfitId: 'outfit-1',
        wornDate: prevMonth,
      ),
      WearLog(
        id: 'log-2',
        memberId: 'member-1',
        garmentId: 'g2',
        outfitId: 'outfit-1',
        wornDate: prevMonth,
      ),
    ];

    await _pumpCalendar(
      tester,
      monthLogs: logs,
      outfits: const <Outfit>[outfit],
    );

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();

    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();

    expect(find.text('Plan outfit for this date'), findsNothing);
    expect(find.text('No outfit recorded for this date'), findsNothing);
    expect(find.text('Denim Classic'), findsOneWidget);
    expect(find.text('Worn'), findsOneWidget);
  });

  testWidgets('choice sheet renders without overflow on compact viewport', (
    WidgetTester tester,
  ) async {
    await _pumpCalendar(tester, surfaceSize: _compactSurface);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Plan outfit for this date'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('AI Stylist / Smart Build'), findsOneWidget);
    expect(find.text('Choose from Saved Outfits'), findsOneWidget);
    expect(find.text('Build Manually'), findsOneWidget);
  });

  testWidgets(
    'AI Stylist / Smart Build opens OutfitBuilderScreen directly in smart mode',
    (WidgetTester tester) async {
      await _pumpCalendar(tester);

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Plan outfit for this date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AI Stylist / Smart Build'));
      await tester.pumpAndSettle();

      expect(find.byType(OutfitBuilderScreen), findsOneWidget);
      expect(find.text('Build around a hero piece'), findsOneWidget);
    },
  );

  testWidgets(
    'Build Manually opens OutfitBuilderScreen in manual mode with targetDate',
    (WidgetTester tester) async {
      await _pumpCalendar(tester);

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Plan outfit for this date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Build Manually'));
      await tester.pumpAndSettle();

      expect(find.byType(OutfitBuilderScreen), findsOneWidget);
      expect(find.text('Build around a hero piece'), findsNothing);
    },
  );

  testWidgets(
    'Choose from Saved Outfits opens picker and assigns outfit to targetDate',
    (WidgetTester tester) async {
      const Outfit savedOutfit = Outfit(
        id: 'saved-1',
        memberId: 'member-1',
        name: 'White Shirt + Black Pants',
        garmentIds: <String>['g1', 'g2'],
      );

      await _pumpCalendar(
        tester,
        outfits: const <Outfit>[savedOutfit],
      );

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Plan outfit for this date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from Saved Outfits'));
      await tester.pumpAndSettle();

      expect(find.text('Choose Saved Outfit'), findsOneWidget);
      expect(find.text('White Shirt + Black Pants'), findsOneWidget);

      await tester.tap(find.text('White Shirt + Black Pants'));
      await tester.pumpAndSettle();

      expect(find.text('Planned'), findsOneWidget);
      expect(find.text('White Shirt + Black Pants'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Build Manually saves to Saved Outfits, schedules on targetDate, and returns to calendar with date selected',
    (WidgetTester tester) async {
      final _FakeOutfitRepository fakeRepo = _FakeOutfitRepository();
      const FamilyMember member = FamilyMember(
        id: 'member-1',
        name: 'Test',
        relationship: RelationshipType.self,
      );
      const List<Garment> wardrobe = <Garment>[
        Garment(
          id: 'g1',
          name: 'White Shirt',
          category: GarmentCategory.top,
          photoPaths: <String>[],
          photoUrls: <String>[],
          memberId: 'member-1',
        ),
        Garment(
          id: 'g2',
          name: 'Black Jeans',
          category: GarmentCategory.bottom,
          photoPaths: <String>[],
          photoUrls: <String>[],
          memberId: 'member-1',
        ),
      ];

      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.binding.setSurfaceSize(_phoneSurface);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            selectedFamilyMemberProvider.overrideWith((Ref ref) => member),
            outfitRepositoryProvider.overrideWithValue(fakeRepo),
            outfitsProvider.overrideWith((Ref ref) => fakeRepo.stored),
            calendarMonthProvider.overrideWith(
              (Ref ref, DateTime month) async => const <WearLog>[],
            ),
            selectedDayWearHistoryProvider.overrideWith(
              (Ref ref) async => const <WearLog>[],
            ),
            garmentsProvider.overrideWith((Ref ref) async => wardrobe),
          ],
          child: MaterialApp.router(routerConfig: _router()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Plan outfit for this date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Build Manually'));
      await tester.pumpAndSettle();

      expect(find.byType(OutfitBuilderScreen), findsOneWidget);

      await tester.ensureVisible(find.text('White Shirt'));
      await tester.tap(find.text('White Shirt'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Black Jeans'));
      await tester.tap(find.text('Black Jeans'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save outfit'));
      await tester.pumpAndSettle();

      expect(fakeRepo.stored, hasLength(1));
      expect(fakeRepo.stored.single.name, 'White Shirt + Black Jeans');
      expect(find.byType(CalendarScreen), findsOneWidget);
      expect(find.text('Planned'), findsOneWidget);
      expect(find.text('White Shirt + Black Jeans'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
    },
  );
}
