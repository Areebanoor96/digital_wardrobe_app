import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:digital_wardrobe_app/core/providers/app_providers.dart';
import 'package:digital_wardrobe_app/features/outfits/screens/outfit_builder_screen.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime? _selectedDate;
  DateTime _focusedMonth = DateTime.now();

  void _showPlanOptionsModal(BuildContext context, DateTime targetDate) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Color(0xFFF8F7F2),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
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
            const SizedBox(height: 20),
            Text(
              'Plan Outfit (${targetDate.day}/${targetDate.month}/${targetDate.year})',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1C1C1E),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Choose how you want to style this day',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF8E8E93),
              ),
            ),
            const SizedBox(height: 24),

            // Option 1: AI Stylist / Smart Build
            _PlanOptionTile(
              icon: Icons.auto_awesome_rounded,
              title: 'AI Stylist / Smart Build',
              subtitle: 'AI-curated look based on weather & hero piece',
              onTap: () {
                Navigator.pop(sheetContext);
                final String isoDate =
                    '${targetDate.year}-${targetDate.month.toString().padLeft(2, '0')}-${targetDate.day.toString().padLeft(2, '0')}';
                context.push('/ootd/plan/$isoDate');
              },
            ),
            const SizedBox(height: 12),

            // Option 2: Choose from Saved Outfits
            _PlanOptionTile(
              icon: Icons.checkroom_outlined,
              title: 'Choose from Saved Outfits',
              subtitle: 'Pick an existing outfit from your collection',
              onTap: () {
                Navigator.pop(sheetContext);
                context.push('/outfits');
              },
            ),
            const SizedBox(height: 12),

            // Option 3: Build Manually
            _PlanOptionTile(
              icon: Icons.touch_app_outlined,
              title: 'Build Manually',
              subtitle: 'Mix & match items from your wardrobe canvas',
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OutfitBuilderScreen(targetDate: targetDate),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final monthData = ref.watch(
      calendarMonthProvider(
        DateTime(_focusedMonth.year, _focusedMonth.month),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: const Icon(Icons.calendar_today),
        title: const Text('Calendar'),
        centerTitle: true,
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.today),
            onPressed: () {
              setState(() {
                _selectedDate = DateTime.now();
                _focusedMonth = DateTime.now();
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
                  Text(
                    '${_getMonthName(_focusedMonth.month)} ${_focusedMonth.year}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    children: <Widget>[
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () {
                          setState(() {
                            _selectedDate = null;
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
                          setState(() {
                            _selectedDate = null;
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
                  for (final String day in <String>['S', 'M', 'T', 'W', 'T', 'F', 'S'])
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
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) =>
              const Center(child: Text('Could not load calendar data.')),
              data: (logs) {
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    childAspectRatio: 1.0,
                  ),
                  itemCount: 35,
                  itemBuilder: (BuildContext context, int index) {
                    final firstDayOfMonth = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month,
                      1,
                    );
                    final startingWeekday = firstDayOfMonth.weekday % 7;
                    final dayIndex = index - startingWeekday + 1;

                    final daysInMonth = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month + 1,
                      0,
                    ).day;

                    if (dayIndex < 1 || dayIndex > daysInMonth) {
                      return const SizedBox.shrink();
                    }

                    final currentDay = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month,
                      dayIndex,
                    );
                    final bool isSelected = _selectedDate != null &&
                        _selectedDate!.year == currentDay.year &&
                        _selectedDate!.month == currentDay.month &&
                        _selectedDate!.day == currentDay.day;

                    // Check if this date has logged/planned outfits
                    final bool hasOutfit = logs.any(
                          (log) =>
                      log.wornDate.year == currentDay.year &&
                          log.wornDate.month == currentDay.month &&
                          log.wornDate.day == currentDay.day,
                    );

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedDate = currentDay;
                        });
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
                            // Outfit Indicator Dot
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: hasOutfit
                                    ? const Color(0xFFDCE8CF)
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

            // Selected Day Details & Plan Button Section
            _SelectedDaySection(
              selectedDate: _selectedDate,
              onPlanPressed: (date) => _showPlanOptionsModal(context, date),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),

      // Floating Action Button (+) shown when NO specific date is selected yet
      floatingActionButton: _selectedDate == null
          ? FloatingActionButton(
        onPressed: () => _showPlanOptionsModal(context, DateTime.now()),
        backgroundColor: const Color(0xFF1C1C1E),
        child: const Icon(Icons.add, color: Colors.white),
      )
          : null,
    );
  }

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
}

class _SelectedDaySection extends StatelessWidget {
  const _SelectedDaySection({
    required this.selectedDate,
    required this.onPlanPressed,
  });

  final DateTime? selectedDate;
  final ValueChanged<DateTime> onPlanPressed;

  @override
  Widget build(BuildContext context) {
    if (selectedDate == null) {
      return const SizedBox.shrink();
    }

    final String formattedDate =
        '${_getMonthName(selectedDate!.month)} ${selectedDate!.day}, ${selectedDate!.year}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            formattedDate,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => onPlanPressed(selectedDate!),
              icon: const Icon(Icons.auto_awesome, size: 18),
              label: const Text('Plan outfit for this date'),
            ),
          ),
        ],
      ),
    );
  }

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
}

class _PlanOptionTile extends StatelessWidget {
  const _PlanOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Color(0xFFF0F4EC),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: const Color(0xFF1C1C1E), size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1C1C1E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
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
  }
}