import 'package:digital_wardrobe_app/core/providers/app_providers.dart';
import 'package:digital_wardrobe_app/data/models/garment.dart';
import 'package:digital_wardrobe_app/data/models/outfit.dart';
import 'package:digital_wardrobe_app/data/models/wear_log.dart';
import 'package:digital_wardrobe_app/features/alerts/providers/alerts_provider.dart'
    as alerts;
import 'package:digital_wardrobe_app/features/calendar/providers/planned_outfits_provider.dart';
import 'package:digital_wardrobe_app/features/ootd/providers/ootd_provider.dart';
import 'package:digital_wardrobe_app/features/outfits/screens/outfit_builder_screen.dart';
import 'package:digital_wardrobe_app/features/outfits/widgets/outfit_preview_grid.dart';
import 'package:digital_wardrobe_app/features/outfits/widgets/plan_outfit_choice_sheet.dart';
import 'package:digital_wardrobe_app/features/wardrobe/widgets/garment_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _focusedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  void _showPlanOptionsModal(BuildContext context, DateTime targetDate) {
    final DateTime normalizedTarget = normalizeCalendarDate(targetDate);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      showDragHandle: false,
      builder: (BuildContext sheetContext) => PlanOutfitChoiceSheet(
        selectedDate: normalizedTarget,
        onSmartStylist: () {
          Navigator.pop(sheetContext);
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => OutfitBuilderScreen(
                targetDate: normalizedTarget,
                initialSmartBuild: true,
              ),
            ),
          );
        },
        onPickSaved: () {
          Navigator.pop(sheetContext);
          _showSavedOutfitsPicker(context, normalizedTarget);
        },
        onBuildManually: () {
          Navigator.pop(sheetContext);
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => OutfitBuilderScreen(
                targetDate: normalizedTarget,
                initialSmartBuild: false,
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showSavedOutfitsPicker(
    BuildContext context,
    DateTime targetDate,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      showDragHandle: false,
      builder: (BuildContext sheetContext) => _SavedOutfitPickerSheet(
        targetDate: targetDate,
        onSelected: (Outfit outfit) async {
          await ref
              .read(plannedOutfitsProvider.notifier)
              .assignOutfit(date: targetDate, outfitId: outfit.id);
          ref.read(selectedCalendarDayProvider.notifier).state = targetDate;
          ref.invalidate(
            calendarMonthProvider(DateTime(targetDate.year, targetDate.month)),
          );
          ref.invalidate(selectedDayWearHistoryProvider);
          if (!sheetContext.mounted) {
            return;
          }
          Navigator.pop(sheetContext);
          if (!context.mounted) {
            return;
          }
          final String label = outfit.name?.trim().isNotEmpty == true
              ? outfit.name!.trim()
              : 'Outfit';
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  'Planned "$label" for ${_formatLongDate(targetDate)}.',
                ),
              ),
            );
        },
        onBuildNew: () {
          Navigator.pop(sheetContext);
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => OutfitBuilderScreen(targetDate: targetDate),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showLogPastWearSheet(
    BuildContext context,
    DateTime targetDate,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      showDragHandle: false,
      builder: (BuildContext sheetContext) => _LogPastWearSheet(
        targetDate: targetDate,
        onLogOutfit: (Outfit outfit) async {
          await ref
              .read(wearOutfitControllerProvider.notifier)
              .wearOutfit(outfit, wornDate: targetDate);
          if (ref.read(wearOutfitControllerProvider).hasError) {
            return false;
          }
          ref.invalidate(ootdWearHistoryProvider);
          return true;
        },
        onLogGarments: (List<Garment> garments) async {
          final selectedMember = ref.read(selectedFamilyMemberProvider);
          if (selectedMember == null) {
            return false;
          }
          final repo = ref.read(wearLogRepositoryProvider);
          for (final Garment garment in garments) {
            await repo.createWearLog(
              memberId: selectedMember.id,
              garmentId: garment.id,
              wornDate: targetDate,
            );
            ref.invalidate(garmentProvider(garment.id));
            ref.invalidate(garmentWearHistoryProvider(garment.id));
          }
          ref.invalidate(garmentsProvider);
          ref.invalidate(recentWearActivityProvider);
          ref.invalidate(ootdWearHistoryProvider);
          ref.invalidate(
            calendarMonthProvider(DateTime(targetDate.year, targetDate.month)),
          );
          ref.invalidate(selectedDayWearHistoryProvider);
          ref.invalidate(analyticsSummaryProvider);
          ref.invalidate(alerts.alertsProvider);
          return true;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DateTime? selectedDate = ref.watch(selectedCalendarDayProvider);
    final AsyncValue<List<WearLog>> monthData = ref.watch(
      calendarMonthProvider(
        DateTime(_focusedMonth.year, _focusedMonth.month),
      ),
    );
    final Map<String, List<String>> plannedMap =
        ref.watch(plannedOutfitsProvider).valueOrNull ??
        const <String, List<String>>{};
    final List<Outfit> savedOutfits =
        ref.watch(outfitsProvider).valueOrNull ?? const <Outfit>[];
    final List<Garment> garments =
        ref.watch(garmentsProvider).valueOrNull ?? const <Garment>[];

    return Scaffold(
      appBar: AppBar(
        leading: const Icon(Icons.calendar_today),
        title: const Text('Calendar'),
        centerTitle: true,
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.today),
            onPressed: () {
              final DateTime today = normalizeCalendarDate(DateTime.now());
              ref.read(selectedCalendarDayProvider.notifier).state = today;
              setState(() {
                _focusedMonth = DateTime(today.year, today.month);
              });
            },
            tooltip: 'Today',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Month Header & Navigation
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${_getMonthName(_focusedMonth.month)} ${_focusedMonth.year}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Row(
                    children: <Widget>[
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () {
                          ref.read(selectedCalendarDayProvider.notifier).state =
                              null;
                          setState(() {
                            _focusedMonth = DateTime(
                              _focusedMonth.year,
                              _focusedMonth.month - 1,
                            );
                          });
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () {
                          ref.read(selectedCalendarDayProvider.notifier).state =
                              null;
                          setState(() {
                            _focusedMonth = DateTime(
                              _focusedMonth.year,
                              _focusedMonth.month + 1,
                            );
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Weekday Header Row (S M T W T F S)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: <Widget>[
                  for (final String day in <String>[
                    'S',
                    'M',
                    'T',
                    'W',
                    'T',
                    'F',
                    'S',
                  ])
                    Expanded(
                      child: Center(
                        child: Text(
                          day,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF8E8E93),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Calendar Grid Widget
            monthData.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: Text('Could not load calendar data.')),
              ),
              data: (List<WearLog> logs) {
                final DateTime firstDayOfMonth = DateTime(
                  _focusedMonth.year,
                  _focusedMonth.month,
                  1,
                );
                final int startingWeekday = firstDayOfMonth.weekday % 7;
                final int daysInMonth = DateTime(
                  _focusedMonth.year,
                  _focusedMonth.month + 1,
                  0,
                ).day;
                final int totalCells =
                    ((startingWeekday + daysInMonth + 6) ~/ 7) * 7;

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    childAspectRatio: 1.0,
                  ),
                  itemCount: totalCells,
                  itemBuilder: (BuildContext context, int index) {
                    final int dayIndex = index - startingWeekday + 1;

                    if (dayIndex < 1 || dayIndex > daysInMonth) {
                      return const SizedBox.shrink();
                    }

                    final DateTime currentDay = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month,
                      dayIndex,
                    );
                    final bool isSelected =
                        selectedDate != null &&
                        _sameDay(selectedDate, currentDay);

                    final bool hasWornLog = logs.any(
                      (WearLog log) => _sameDay(log.wornDate, currentDay),
                    );
                    final bool hasPlannedOutfit =
                        (plannedMap[calendarDateKey(currentDay)] ??
                                const <String>[])
                            .isNotEmpty;
                    final bool hasOutfit = hasWornLog || hasPlannedOutfit;

                    return GestureDetector(
                      onTap: () {
                        ref.read(selectedCalendarDayProvider.notifier).state =
                            currentDay;
                      },
                      child: Container(
                        margin: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF1C1C1E)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF1C1C1E)
                                : const Color(0xFFE5E5EA),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              '$dayIndex',
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFF1C1C1E),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: hasOutfit
                                    ? (isSelected
                                          ? const Color(0xFFDCE8CF)
                                          : const Color(0xFF4A5D4E))
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 24),

            // Selected Day Details & Actions
            _SelectedDaySection(
              selectedDate: selectedDate,
              monthLogs: monthData.valueOrNull ?? const <WearLog>[],
              plannedOutfitIds: selectedDate == null
                  ? const <String>[]
                  : (plannedMap[calendarDateKey(selectedDate)] ??
                        const <String>[]),
              savedOutfits: savedOutfits,
              garments: garments,
              onPlanPressed: (DateTime date) =>
                  _showPlanOptionsModal(context, date),
              onLogPastWearPressed: (DateTime date) =>
                  _showLogPastWearSheet(context, date),
              onRemovePlannedOutfit: (DateTime date, String outfitId) async {
                await ref
                    .read(plannedOutfitsProvider.notifier)
                    .removeOutfit(date: date, outfitId: outfitId);
              },
              onWearPlannedToday: (Outfit outfit) async {
                await ref
                    .read(wearOutfitControllerProvider.notifier)
                    .wearOutfit(outfit);
                if (!context.mounted) return;
                final bool hasError = ref
                    .read(wearOutfitControllerProvider)
                    .hasError;
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        hasError
                            ? 'Could not record outfit wear.'
                            : 'Outfit logged as worn today!',
                      ),
                    ),
                  );
              },
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),

      // Single primary trigger: show '+' FAB only when no specific date is selected.
      floatingActionButton: selectedDate == null
          ? FloatingActionButton(
              onPressed: () => _showPlanOptionsModal(
                context,
                normalizeCalendarDate(DateTime.now()),
              ),
              backgroundColor: const Color(0xFF1C1C1E),
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
    );
  }
}

class _SelectedDaySection extends StatelessWidget {
  const _SelectedDaySection({
    required this.selectedDate,
    required this.monthLogs,
    required this.plannedOutfitIds,
    required this.savedOutfits,
    required this.garments,
    required this.onPlanPressed,
    required this.onLogPastWearPressed,
    required this.onRemovePlannedOutfit,
    required this.onWearPlannedToday,
  });

  final DateTime? selectedDate;
  final List<WearLog> monthLogs;
  final List<String> plannedOutfitIds;
  final List<Outfit> savedOutfits;
  final List<Garment> garments;
  final ValueChanged<DateTime> onPlanPressed;
  final ValueChanged<DateTime> onLogPastWearPressed;
  final void Function(DateTime date, String outfitId) onRemovePlannedOutfit;
  final ValueChanged<Outfit> onWearPlannedToday;

  @override
  Widget build(BuildContext context) {
    if (selectedDate == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Text(
          'Select a day to view recorded looks or plan an outfit.',
          style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
        ),
      );
    }

    final DateTime dayOnly = normalizeCalendarDate(selectedDate!);
    final DateTime today = normalizeCalendarDate(DateTime.now());
    final bool isPastDate = dayOnly.isBefore(today);
    final bool isToday = _sameDay(dayOnly, today);
    final String formattedDate = _formatLongDate(dayOnly);

    final List<WearLog> dayLogs = monthLogs
        .where((WearLog log) => _sameDay(log.wornDate, dayOnly))
        .toList();

    // Group worn logs by outfitId when present, keeping individual garment wears separate.
    final Map<String, List<WearLog>> wornByOutfit = <String, List<WearLog>>{};
    final List<WearLog> standaloneWears = <WearLog>[];
    for (final WearLog log in dayLogs) {
      if (log.outfitId != null) {
        wornByOutfit
            .putIfAbsent(log.outfitId!, () => <WearLog>[])
            .add(log);
      } else {
        standaloneWears.add(log);
      }
    }

    final List<Outfit> plannedOutfits = plannedOutfitIds
        .map(
          (String id) =>
              savedOutfits.where((Outfit o) => o.id == id).firstOrNull,
        )
        .whereType<Outfit>()
        .toList();

    final bool hasRecordedWear = dayLogs.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            formattedDate,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),

          if (isPastDate) ...<Widget>[
            if (!hasRecordedWear)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5E5EA)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'No outfit recorded for this date',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF636366),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: () => onLogPastWearPressed(dayOnly),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        foregroundColor: const Color(0xFF4A5D4E),
                      ),
                      icon: const Icon(Icons.history_rounded, size: 16),
                      label: const Text(
                        'Log past wear',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else ...<Widget>[
              ..._buildWornEntries(
                context,
                wornByOutfit: wornByOutfit,
                standaloneWears: standaloneWears,
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => onLogPastWearPressed(dayOnly),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: const Color(0xFF4A5D4E),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text(
                    'Log past wear',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ] else ...<Widget>[
            // Today or Future date (>= today)
            if (plannedOutfits.isNotEmpty) ...<Widget>[
              for (final Outfit outfit in plannedOutfits)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _PlannedOutfitCard(
                    outfit: outfit,
                    garments: _garmentsForIds(outfit.garmentIds),
                    showWearButton: isToday,
                    onTap: () => context.push('/outfits/${outfit.id}'),
                    onRemove: () => onRemovePlannedOutfit(dayOnly, outfit.id),
                    onWearToday: () => onWearPlannedToday(outfit),
                  ),
                ),
            ],
            if (isToday && hasRecordedWear) ...<Widget>[
              ..._buildWornEntries(
                context,
                wornByOutfit: wornByOutfit,
                standaloneWears: standaloneWears,
              ),
            ],
            if (plannedOutfits.isEmpty && !(isToday && hasRecordedWear))
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'No outfit planned for this date yet.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => onPlanPressed(dayOnly),
                icon: const Icon(Icons.auto_awesome, size: 18),
                label: const Text('Plan outfit for this date'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildWornEntries(
    BuildContext context, {
    required Map<String, List<WearLog>> wornByOutfit,
    required List<WearLog> standaloneWears,
  }) {
    final List<Widget> widgets = <Widget>[];

    for (final MapEntry<String, List<WearLog>> entry in wornByOutfit.entries) {
      final Outfit? outfit = savedOutfits
          .where((Outfit o) => o.id == entry.key)
          .firstOrNull;
      final List<String> garmentIds = outfit != null
          ? outfit.garmentIds
          : entry.value.map((WearLog l) => l.garmentId).toSet().toList();
      final List<Garment> items = _garmentsForIds(garmentIds);

      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _WornOutfitCard(
            title: outfit?.name?.trim().isNotEmpty == true
                ? outfit!.name!.trim()
                : 'Worn Outfit',
            garments: items,
            garmentCount: garmentIds.length,
            eventName: entry.value.first.eventName,
            onTap: outfit != null
                ? () => context.push('/outfits/${outfit.id}')
                : null,
          ),
        ),
      );
    }

    for (final WearLog log in standaloneWears) {
      final Garment? garment = garments
          .where((Garment g) => g.id == log.garmentId)
          .firstOrNull;
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _WornGarmentCard(garment: garment, log: log),
        ),
      );
    }

    return widgets;
  }

  List<Garment> _garmentsForIds(List<String> ids) {
    return ids
        .map(
          (String id) =>
              garments.where((Garment g) => g.id == id).firstOrNull,
        )
        .whereType<Garment>()
        .toList();
  }
}

class _PlannedOutfitCard extends StatelessWidget {
  const _PlannedOutfitCard({
    required this.outfit,
    required this.garments,
    required this.showWearButton,
    required this.onTap,
    required this.onRemove,
    required this.onWearToday,
  });

  final Outfit outfit;
  final List<Garment> garments;
  final bool showWearButton;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final VoidCallback onWearToday;

  @override
  Widget build(BuildContext context) {
    final String title = outfit.name?.trim().isNotEmpty == true
        ? outfit.name!.trim()
        : 'Untitled outfit';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE5E5EA)),
          ),
          child: Row(
            children: <Widget>[
              OutfitPreviewGrid(garments: garments, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCE8CF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Planned',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1C1C1E),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1C1C1E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${outfit.garmentIds.length} garment${outfit.garmentIds.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF8E8E93),
                      ),
                    ),
                  ],
                ),
              ),
              if (showWearButton)
                TextButton(
                  onPressed: onWearToday,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF4A5D4E),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Text('Wear'),
                ),
              IconButton(
                onPressed: onRemove,
                icon: const Icon(Icons.close, size: 18),
                color: const Color(0xFF8E8E93),
                tooltip: 'Remove from date',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WornOutfitCard extends StatelessWidget {
  const _WornOutfitCard({
    required this.title,
    required this.garments,
    required this.garmentCount,
    this.eventName,
    this.onTap,
  });

  final String title;
  final List<Garment> garments;
  final int garmentCount;
  final String? eventName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE5E5EA)),
          ),
          child: Row(
            children: <Widget>[
              OutfitPreviewGrid(garments: garments, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F4EC),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Worn',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF4A5D4E),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1C1C1E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      <String>[
                        '$garmentCount garment${garmentCount == 1 ? '' : 's'}',
                        if (eventName != null && eventName!.isNotEmpty)
                          eventName!,
                      ].join(' · '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF8E8E93),
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF8E8E93),
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WornGarmentCard extends StatelessWidget {
  const _WornGarmentCard({required this.garment, required this.log});

  final Garment? garment;
  final WearLog log;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E5EA)),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 52,
            height: 52,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: GarmentImage(imageUrl: garment?.coverImageUrl),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  garment?.name ?? 'Garment worn',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1C1C1E),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  log.eventName?.isNotEmpty == true
                      ? 'Worn · ${log.eventName}'
                      : 'Worn',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8E8E93),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedOutfitPickerSheet extends ConsumerWidget {
  const _SavedOutfitPickerSheet({
    required this.targetDate,
    required this.onSelected,
    required this.onBuildNew,
  });

  final DateTime targetDate;
  final ValueChanged<Outfit> onSelected;
  final VoidCallback onBuildNew;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Outfit>> outfitsAsync = ref.watch(outfitsProvider);
    final List<Garment> wardrobe =
        ref.watch(garmentsProvider).valueOrNull ?? const <Garment>[];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.72,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF8F7F2),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E5EA),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Choose Saved Outfit',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1C1C1E),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Assign a saved look to ${_formatLongDate(targetDate)}',
                style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: outfitsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: Text('Could not load saved outfits.')),
                  ),
                  data: (List<Outfit> saved) {
                    if (saved.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Text(
                              'No saved outfits yet.',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Save an OOTD suggestion or build an outfit first.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF8E8E93),
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              onPressed: onBuildNew,
                              child: const Text('Build an outfit'),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: saved.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (BuildContext context, int index) {
                        final Outfit outfit = saved[index];
                        final List<Garment> items = outfit.garmentIds
                            .map(
                              (String id) => wardrobe
                                  .where((Garment g) => g.id == id)
                                  .firstOrNull,
                            )
                            .whereType<Garment>()
                            .toList();
                        final String title =
                            outfit.name?.trim().isNotEmpty == true
                            ? outfit.name!.trim()
                            : 'Untitled outfit';

                        return Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            onTap: () => onSelected(outfit),
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: <Widget>[
                                  OutfitPreviewGrid(garments: items, size: 56),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF1C1C1E),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${outfit.garmentIds.length} garment${outfit.garmentIds.length == 1 ? '' : 's'}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF8E8E93),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFF8E8E93),
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogPastWearSheet extends ConsumerStatefulWidget {
  const _LogPastWearSheet({
    required this.targetDate,
    required this.onLogOutfit,
    required this.onLogGarments,
  });

  final DateTime targetDate;
  final Future<bool> Function(Outfit outfit) onLogOutfit;
  final Future<bool> Function(List<Garment> garments) onLogGarments;

  @override
  ConsumerState<_LogPastWearSheet> createState() => _LogPastWearSheetState();
}

class _LogPastWearSheetState extends ConsumerState<_LogPastWearSheet> {
  bool _showGarments = false;
  bool _submitting = false;
  final Set<String> _selectedGarmentIds = <String>{};

  Future<void> _submitOutfit(Outfit outfit) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final bool ok = await widget.onLogOutfit(outfit);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Logged past wear for ${_formatLongDate(widget.targetDate)}.',
            ),
          ),
        );
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not record past wear.')),
        );
    }
  }

  Future<void> _submitGarments(List<Garment> wardrobe) async {
    if (_submitting || _selectedGarmentIds.isEmpty) return;
    setState(() => _submitting = true);
    final List<Garment> selected = wardrobe
        .where((Garment g) => _selectedGarmentIds.contains(g.id))
        .toList();
    final bool ok = await widget.onLogGarments(selected);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Logged past wear for ${_formatLongDate(widget.targetDate)}.',
            ),
          ),
        );
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not record past wear.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Outfit> savedOutfits =
        ref.watch(outfitsProvider).valueOrNull ?? const <Outfit>[];
    final List<Garment> wardrobe =
        ref.watch(garmentsProvider).valueOrNull ?? const <Garment>[];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.76,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF8F7F2),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E5EA),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Log Past Wear',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1C1C1E),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Record what you wore on ${_formatLongDate(widget.targetDate)}',
                style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
              ),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                segments: const <ButtonSegment<bool>>[
                  ButtonSegment<bool>(
                    value: false,
                    label: Text('Saved Outfits'),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    label: Text('Garments'),
                  ),
                ],
                selected: <bool>{_showGarments},
                onSelectionChanged: _submitting
                    ? null
                    : (Set<bool> selection) {
                        setState(() => _showGarments = selection.first);
                      },
              ),
              const SizedBox(height: 12),
              Flexible(
                child: !_showGarments
                    ? (savedOutfits.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Center(
                                child: Text(
                                  'No saved outfits yet. Switch to Garments to log items.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Color(0xFF8E8E93)),
                                ),
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              itemCount: savedOutfits.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (BuildContext context, int index) {
                                final Outfit outfit = savedOutfits[index];
                                final List<Garment> items = outfit.garmentIds
                                    .map(
                                      (String id) => wardrobe
                                          .where((Garment g) => g.id == id)
                                          .firstOrNull,
                                    )
                                    .whereType<Garment>()
                                    .toList();
                                final String title =
                                    outfit.name?.trim().isNotEmpty == true
                                    ? outfit.name!.trim()
                                    : 'Untitled outfit';
                                return Material(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  child: InkWell(
                                    onTap: _submitting
                                        ? null
                                        : () => _submitOutfit(outfit),
                                    borderRadius: BorderRadius.circular(16),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        children: <Widget>[
                                          OutfitPreviewGrid(
                                            garments: items,
                                            size: 52,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          const Icon(
                                            Icons.add_circle_outline,
                                            color: Color(0xFF4A5D4E),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ))
                    : (wardrobe.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Center(
                                child: Text(
                                  'No garments in your wardrobe yet.',
                                  style: TextStyle(color: Color(0xFF8E8E93)),
                                ),
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              itemCount: wardrobe.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (BuildContext context, int index) {
                                final Garment garment = wardrobe[index];
                                final bool checked = _selectedGarmentIds
                                    .contains(garment.id);
                                return Material(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  child: CheckboxListTile(
                                    value: checked,
                                    onChanged: _submitting
                                        ? null
                                        : (bool? val) {
                                            setState(() {
                                              if (val == true) {
                                                _selectedGarmentIds.add(
                                                  garment.id,
                                                );
                                              } else {
                                                _selectedGarmentIds.remove(
                                                  garment.id,
                                                );
                                              }
                                            });
                                          },
                                    secondary: SizedBox(
                                      width: 44,
                                      height: 44,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: GarmentImage(
                                          imageUrl: garment.coverImageUrl,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      garment.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(garment.category.label),
                                  ),
                                );
                              },
                            )),
              ),
              if (_showGarments && wardrobe.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submitting || _selectedGarmentIds.isEmpty
                        ? null
                        : () => _submitGarments(wardrobe),
                    child: Text(
                      _submitting
                          ? 'Logging...'
                          : 'Log ${_selectedGarmentIds.length} item${_selectedGarmentIds.length == 1 ? '' : 's'}',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

String _getMonthName(int month) {
  const List<String> months = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return months[month - 1];
}

String _formatLongDate(DateTime date) =>
    '${_getMonthName(date.month)} ${date.day}, ${date.year}';
