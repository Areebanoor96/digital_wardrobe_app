import 'dart:async';

import 'package:digital_wardrobe_app/core/providers/app_providers.dart';
import 'package:digital_wardrobe_app/data/models/garment.dart';
import 'package:digital_wardrobe_app/data/models/outfit.dart';
import 'package:digital_wardrobe_app/data/models/wear_log.dart';
import 'package:digital_wardrobe_app/features/alerts/providers/alerts_provider.dart'
    as alerts;
import 'package:digital_wardrobe_app/features/ootd/models/weather_data.dart';
import 'package:digital_wardrobe_app/features/ootd/providers/weather_provider.dart';
import 'package:digital_wardrobe_app/features/ootd/services/outfit_recommendation_service.dart';
import 'package:digital_wardrobe_app/features/outfits/models/outfit_context.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final StateProvider<OutfitContext> ootdContextProvider =
    StateProvider<OutfitContext>((Ref ref) => const OutfitContext());

final StateProvider<int> ootdRefreshTokenProvider =
    StateProvider<int>((Ref ref) => 0);

final FutureProvider<List<WearLog>> ootdWearHistoryProvider =
    FutureProvider<List<WearLog>>((Ref ref) async {
      final selectedMember = ref.watch(selectedFamilyMemberProvider);

      if (selectedMember == null) {
        return const <WearLog>[];
      }

      return ref
          .watch(wearLogRepositoryProvider)
          .fetchRecommendationWearHistory(memberId: selectedMember.id);
    });

final ootdProvider = FutureProvider<OutfitRecommendation>((Ref ref) {
  final List<Garment> garments =
      ref.watch(garmentsProvider).valueOrNull ?? const <Garment>[];

  final List<WearLog> wearLogs =
      ref.watch(ootdWearHistoryProvider).valueOrNull ?? const <WearLog>[];

  final WeatherData? weather = ref.watch(ootdWeatherProvider).valueOrNull;

  final OutfitContext context = ref.watch(ootdContextProvider);

  final int rotateBy = ref.watch(ootdRefreshTokenProvider);

  const OutfitRecommendationService service = OutfitRecommendationService();

  final String? memberId = ref.watch(selectedFamilyMemberProvider)?.id;

  if (!service.isEligibleForRecommendation(garments, memberId: memberId)) {
    return const OutfitRecommendation(
      garments: <Garment>[],
      reason:
          'Add clean garments that can make either top + bottom + shoes '
          'or dress + shoes to get an outfit suggestion.',
    );
  }

  return service.recommend(
    allGarments: garments,
    wearLogs: wearLogs,
    context: context,
    weather: weather,
    memberId: memberId,
    rotateBy: rotateBy,
  );
});

/// Generates an OOTD recommendation for a specific local calendar date
/// (date-only). The requested date becomes the recommendation context date and
/// drives date-specific weather. Reuses the exact same
/// [OutfitRecommendationService] pipeline as today's [ootdProvider].
///
/// Returns a recommendation whose reason/score reflect the requested date even
/// when weather is unavailable for it (the engine's non-weather rules still
/// apply the same graceful fallback as today).
final FutureProviderFamily<OutfitRecommendation, DateTime> ootdForDateProvider =
    FutureProvider.family<OutfitRecommendation, DateTime>((
      Ref ref,
      DateTime date,
    ) async {
      final DateTime day = DateTime(date.year, date.month, date.day);

      final List<Garment> garments =
          ref.watch(garmentsProvider).valueOrNull ?? const <Garment>[];

      final List<WearLog> wearLogs =
          ref.watch(ootdWearHistoryProvider).valueOrNull ?? const <WearLog>[];

      final WeatherData? weather = ref
          .watch(ootdWeatherForDateProvider(day))
          .valueOrNull;

      final OutfitContext context = ref.watch(ootdContextProvider);

      const OutfitRecommendationService service = OutfitRecommendationService();

      final String? memberId = ref.watch(selectedFamilyMemberProvider)?.id;

      if (!service.isEligibleForRecommendation(garments, memberId: memberId)) {
        return const OutfitRecommendation(
          garments: <Garment>[],
          reason:
              'Add clean garments that can make either top + bottom + shoes '
              'or dress + shoes to get an outfit suggestion.',
        );
      }

      return service.recommend(
        allGarments: garments,
        wearLogs: wearLogs,
        context: context,
        weather: weather == null || !weather.available ? null : weather,
        memberId: memberId,
        now: day,
      );
    });

/// Canonical order-independent key for a set of garment IDs.
String canonicalOutfitGarmentKey(Iterable<String> garmentIds) {
  final List<String> sorted = garmentIds.toSet().toList()..sort();
  return sorted.join('|');
}

/// Generates a concise, readable default title from [garments].
String buildDefaultOotdTitle(List<Garment> garments) {
  final List<String> names = garments
      .map((Garment garment) => garment.name.trim())
      .where((String name) => name.isNotEmpty)
      .toList();
  if (names.isEmpty) {
    return 'Saved Look';
  }
  if (names.length == 1) {
    return names.first;
  }
  if (names.length == 2) {
    return '${names[0]} + ${names[1]}';
  }
  return '${names[0]} + ${names[1]} (+${names.length - 2})';
}

final ootdActionControllerProvider =
    AutoDisposeAsyncNotifierProvider<OotdActionController, void>(
      OotdActionController.new,
    );

class OotdActionController extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  /// Toggles saving [garments] as a bookmark in Saved Outfits without creating
  /// duplicates. Returns `true` when saved, `false` when unsaved, or `null` on
  /// failure/no-op.
  Future<bool?> toggleSaveOutfit(
    List<Garment> garments, {
    String? name,
  }) async {
    final selectedMember = ref.read(selectedFamilyMemberProvider);

    if (selectedMember == null) {
      state = AsyncError<void>(
        StateError('No wardrobe profile is selected.'),
        StackTrace.current,
      );
      return null;
    }

    if (garments.isEmpty) {
      return null;
    }

    state = const AsyncLoading<void>();
    bool? savedNow;

    state = await AsyncValue.guard(() async {
      final repo = ref.read(outfitRepositoryProvider);
      final List<Outfit> existing =
          ref.read(outfitsProvider).valueOrNull ??
          await repo.fetchOutfits(memberId: selectedMember.id);
      final List<String> garmentIds =
          garments.map((Garment garment) => garment.id).toList();
      final String targetKey = canonicalOutfitGarmentKey(garmentIds);

      final List<Outfit> matches = existing
          .where(
            (Outfit outfit) =>
                canonicalOutfitGarmentKey(outfit.garmentIds) == targetKey,
          )
          .toList();

      if (matches.isNotEmpty) {
        for (final Outfit match in matches) {
          await repo.deleteOutfit(
            outfitId: match.id,
            memberId: selectedMember.id,
          );
        }
        savedNow = false;
      } else {
        final String resolvedName =
            name != null && name.trim().isNotEmpty
                ? name.trim()
                : buildDefaultOotdTitle(garments);
        final Garment? coverGarment = garments
            .where((Garment garment) => garment.photoPaths.isNotEmpty)
            .firstOrNull;
        await repo.saveOutfit(
          memberId: selectedMember.id,
          name: resolvedName,
          garmentIds: garmentIds,
          coverPhotoUrl: coverGarment?.photoPaths.first,
        );
        savedNow = true;
      }

      ref.invalidate(outfitsProvider);
    });

    return state.hasError ? null : savedNow;
  }

  Future<bool?> saveAsOutfit(List<Garment> garments, {String? name}) {
    return toggleSaveOutfit(garments, name: name);
  }

  Future<bool> wearOutfit(
    List<Garment> garments, {
    String eventName = 'OOTD',
    LaundryStatus? laundryStatusAfter,
    String? notes,
  }) async {
    final selectedMember = ref.read(selectedFamilyMemberProvider);

    if (selectedMember == null) {
      state = AsyncError<void>(
        StateError('No wardrobe profile is selected.'),
        StackTrace.current,
      );
      return false;
    }

    state = const AsyncLoading<void>();

    state = await AsyncValue.guard(() async {
      final WeatherData? weather = ref.read(ootdWeatherProvider).valueOrNull;

      for (final Garment garment in garments) {
        await ref
            .read(wearLogRepositoryProvider)
            .createWearLog(
              memberId: selectedMember.id,
              garmentId: garment.id,
              eventName: eventName,
              laundryStatusAfter: laundryStatusAfter,
              notes: notes,
              weatherTemp: weather?.temperature,
              weatherCondition: weather?.condition,
            );
      }
    });

    if (!state.hasError) {
      ref.invalidate(garmentsProvider);
      ref.invalidate(recentWearActivityProvider);
      ref.invalidate(ootdWearHistoryProvider);
      ref.invalidate(calendarMonthProvider);
      ref.invalidate(selectedDayWearHistoryProvider);
      ref.invalidate(analyticsSummaryProvider);
      ref.invalidate(alerts.alertsProvider);

      for (final Garment garment in garments) {
        ref.invalidate(garmentProvider(garment.id));
        ref.invalidate(garmentWearHistoryProvider(garment.id));
      }
      return true;
    }
    return false;
  }
}
