import 'package:digital_wardrobe_app/core/providers/app_providers.dart';
import 'package:digital_wardrobe_app/core/theme/app_typography.dart';
import 'package:digital_wardrobe_app/core/widgets/app_feedback.dart';
import 'package:digital_wardrobe_app/core/widgets/back_arrow_button.dart';
import 'package:digital_wardrobe_app/data/models/garment.dart';
import 'package:digital_wardrobe_app/data/models/outfit.dart';
import 'package:digital_wardrobe_app/data/models/wear_log.dart';
import 'package:digital_wardrobe_app/features/calendar/screens/calendar_screen.dart';
import 'package:digital_wardrobe_app/features/ootd/providers/ootd_provider.dart';
import 'package:digital_wardrobe_app/features/ootd/services/outfit_recommendation_service.dart';
import 'package:digital_wardrobe_app/features/ootd/widgets/ootd_card.dart';
import 'package:digital_wardrobe_app/features/outfits/models/outfit_context.dart';
import 'package:digital_wardrobe_app/features/outfits/widgets/outfit_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class OutfitsScreen extends ConsumerStatefulWidget {
  const OutfitsScreen({
    super.key,
    this.canNavigateBack = false,
    this.onNavigateBack,
  });

  final bool canNavigateBack;
  final VoidCallback? onNavigateBack;

  @override
  ConsumerState<OutfitsScreen> createState() => _OutfitsScreenState();
}

class _OutfitsScreenState extends ConsumerState<OutfitsScreen> {
  int _selectedTabIndex = 0;
  final Set<String> _sessionWornKeys = <String>{};

  bool _isRecommendationSaved(
    OutfitRecommendation rec,
    List<Outfit> savedOutfits,
  ) {
    if (rec.garments.isEmpty) {
      return false;
    }
    final String key = canonicalOutfitGarmentKey(
      rec.garments.map((Garment g) => g.id),
    );
    return savedOutfits.any(
      (Outfit o) => canonicalOutfitGarmentKey(o.garmentIds) == key,
    );
  }

  bool _isRecommendationWornToday(
    OutfitRecommendation rec,
    List<WearLog> recentLogs,
  ) {
    if (rec.garments.isEmpty) {
      return false;
    }
    final String key = canonicalOutfitGarmentKey(
      rec.garments.map((Garment g) => g.id),
    );
    if (_sessionWornKeys.contains(key)) {
      return true;
    }
    final DateTime now = DateTime.now();
    final Set<String> wornTodayIds = recentLogs
        .where(
          (WearLog log) =>
              log.wornDate.year == now.year &&
              log.wornDate.month == now.month &&
              log.wornDate.day == now.day,
        )
        .map((WearLog log) => log.garmentId)
        .toSet();
    return rec.garments.every((Garment g) => wornTodayIds.contains(g.id));
  }

  List<Outfit> _deduplicateSavedOutfits(List<Outfit> saved) {
    final Set<String> seenLegacyKeys = <String>{};
    final Set<String> namedKeys = <String>{
      for (final Outfit outfit in saved)
        if (outfit.name != null &&
            outfit.name!.trim().isNotEmpty &&
            outfit.name!.trim() != 'OOTD Recommendation')
          canonicalOutfitGarmentKey(outfit.garmentIds),
    };

    final List<Outfit> result = <Outfit>[];
    for (final Outfit outfit in saved) {
      final bool isLegacyOotd = outfit.name?.trim() == 'OOTD Recommendation';
      if (isLegacyOotd) {
        final String key = canonicalOutfitGarmentKey(outfit.garmentIds);
        if (namedKeys.contains(key) || !seenLegacyKeys.add(key)) {
          continue;
        }
      }
      result.add(outfit);
    }
    return result;
  }

  Future<void> _handleSaveToggle(OutfitRecommendation current) async {
    final bool? savedNow = await ref
        .read(ootdActionControllerProvider.notifier)
        .toggleSaveOutfit(current.garments);
    if (!mounted) {
      return;
    }
    if (savedNow == true) {
      AppFeedback.saved(context);
    } else if (savedNow == false) {
      AppFeedback.removed(context);
    } else {
      AppFeedback.show(
        context,
        'Could not update saved outfit.',
        success: false,
      );
    }
  }

  Future<void> _handleWear(OutfitRecommendation current) async {
    final bool ok = await ref
        .read(ootdActionControllerProvider.notifier)
        .wearOutfit(current.garments);
    if (!mounted) {
      return;
    }
    if (ok) {
      setState(() {
        _sessionWornKeys.add(
          canonicalOutfitGarmentKey(
            current.garments.map((Garment g) => g.id),
          ),
        );
      });
      AppFeedback.wornToday(context);
    } else {
      AppFeedback.show(
        context,
        'Could not record wear.',
        success: false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final outfits = ref.watch(outfitsProvider);
    final garments = ref.watch(garmentsProvider);
    final ootd = ref.watch(ootdProvider);
    final recentLogs =
        ref.watch(recentWearActivityProvider).valueOrNull ?? const <WearLog>[];
    final actionState = ref.watch(ootdActionControllerProvider);

    return Scaffold(
      appBar: AppBar(
        leading: widget.canNavigateBack
            ? BackArrowButton(onPressed: widget.onNavigateBack)
            : null,
        title: Text(
          'My Outfits',
          style: AppTypography.screenTitle(
            context,
            color: const Color(0xFF1C1C1E),
          ),
        ),
      ),
      floatingActionButton: _selectedTabIndex == 0
          ? FloatingActionButton(
              onPressed: () => context.push('/outfits/new'),
              tooltip: 'Create outfit',
              backgroundColor: const Color(0xFF4A5D4E),
              foregroundColor: Colors.white,
              elevation: 2,
              shape: const CircleBorder(),
              child: const Icon(Icons.add, size: 28),
            )
          : null,
      body: Column(
        children: <Widget>[
          // Top Segmented Switcher (Stylist Suggestions / Outfit Calendar)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Container(
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedTabIndex = 0),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: _selectedTabIndex == 0
                              ? const Color(0xFF4A5D4E)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Stylist Suggestions',
                          style: AppTypography.action(
                            context,
                            color: _selectedTabIndex == 0
                                ? Colors.white
                                : const Color(0xFF8E8E93),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedTabIndex = 1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: _selectedTabIndex == 1
                              ? const Color(0xFF4A5D4E)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Outfit Calendar',
                          style: AppTypography.action(
                            context,
                            color: _selectedTabIndex == 1
                                ? Colors.white
                                : const Color(0xFF8E8E93),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Main Body Content based on Tab
          Expanded(
            child: _selectedTabIndex == 0
                ? outfits.when(
              loading: () =>
              const Center(child: CircularProgressIndicator()),
              error: (_, _) => _OutfitFeedback(
                title: 'We could not load your outfits',
                message: 'Check your connection and try again.',
                actionLabel: 'Retry',
                onAction: () => ref.invalidate(outfitsProvider),
              ),
              data: (List<Outfit> rawSaved) {
                final List<Outfit> saved = _deduplicateSavedOutfits(rawSaved);
                final List<Garment> wardrobe =
                    garments.valueOrNull ?? const <Garment>[];
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(outfitsProvider);
                    ref.invalidate(ootdProvider);
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                    children: <Widget>[
                      ootd.when(
                        loading: () => const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Card(
                            elevation: 0,
                            child: SizedBox(
                              height: 180,
                              child: Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                          ),
                        ),
                        error: (_, _) => const SizedBox.shrink(),
                        data: (OutfitRecommendation rec) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: OotdCard(
                            recommendation: rec,
                            onRefresh: () => ref
                                .read(ootdRefreshTokenProvider.notifier)
                                .state++,
                            outfitContext: ref.watch(ootdContextProvider),
                            onContextChanged: (OutfitContext value) {
                              ref
                                  .read(ootdContextProvider.notifier)
                                  .state = value;
                            },
                            isSaved: (OutfitRecommendation current) =>
                                _isRecommendationSaved(current, rawSaved),
                            isWorn: (OutfitRecommendation current) =>
                                _isRecommendationWornToday(current, recentLogs),
                            onSave: actionState.isLoading
                                ? null
                                : _handleSaveToggle,
                            onWear: actionState.isLoading
                                ? null
                                : _handleWear,
                            isSaving: actionState.isLoading,
                            isWearing: actionState.isLoading,
                          ),
                        ),
                      ),
                      if (saved.isEmpty)
                        _OutfitFeedback(
                          title: 'No saved outfits yet',
                          message:
                          'Combine garments from your wardrobe into outfits you can reuse.',
                          actionLabel: 'Create outfit',
                          onAction: () => context.push('/outfits/new'),
                        )
                      else
                        ...saved.map((Outfit outfit) {
                          final List<Garment> items = outfit.garmentIds
                              .map(
                                (String id) => wardrobe
                                .where(
                                  (Garment garment) =>
                              garment.id == id,
                            )
                                .firstOrNull,
                          )
                              .whereType<Garment>()
                              .toList();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: OutfitCard(
                              outfit: outfit,
                              garments: items,
                              onTap: () =>
                                  context.push('/outfits/${outfit.id}'),
                            ),
                          );
                        }),
                    ],
                  ),
                );
              },
            )
                : const CalendarScreen(),
          ),
        ],
      ),
    );
  }
}

class _OutfitFeedback extends StatelessWidget {
  const _OutfitFeedback({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.auto_awesome_outlined,
            size: 64,
            color: Color(0xFF4A5D4E),
          ),
          const SizedBox(height: 16),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF4A5D4E),
                foregroundColor: Colors.white,
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    ),
  );
}