import 'dart:async';

import 'package:digital_wardrobe_app/core/theme/app_spacing.dart';
import 'package:digital_wardrobe_app/core/widgets/app_card.dart';
import 'package:digital_wardrobe_app/core/widgets/app_empty_state.dart';
import 'package:digital_wardrobe_app/core/widgets/app_loading_state.dart';
import 'package:digital_wardrobe_app/core/widgets/back_arrow_button.dart';
import 'package:digital_wardrobe_app/data/models/alert.dart';
import 'package:digital_wardrobe_app/features/alerts/navigation/alert_target_resolver.dart';
import 'package:digital_wardrobe_app/features/alerts/providers/alerts_provider.dart';
import 'package:digital_wardrobe_app/features/alerts/widgets/alert_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

enum _AlertFilter {
  all('All'),
  ootd('OOTD'),
  laundry('Laundry'),
  unused('Unused'),
  growth('Growth');

  const _AlertFilter(this.label);
  final String label;

  bool matches(Alert alert) => switch (this) {
    _AlertFilter.all => true,
    _AlertFilter.ootd => alert.type == AlertType.ootd,
    _AlertFilter.laundry => alert.type == AlertType.laundry,
    _AlertFilter.unused => alert.type == AlertType.unused,
    _AlertFilter.growth => alert.type == AlertType.growth,
  };
}

class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({
    super.key,
    this.canNavigateBack = false,
    this.onNavigateBack,
  });

  final bool canNavigateBack;
  final VoidCallback? onNavigateBack;

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  _AlertFilter _selectedFilter = _AlertFilter.all;

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<Alert>> alerts = ref.watch(alertsProvider);
    final bool isRefreshing = alerts.isLoading;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F2), // Warm Cream Theme Accent
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: widget.canNavigateBack
            ? BackArrowButton(onPressed: widget.onNavigateBack)
            : null,
        actions: <Widget>[
          IconButton(
            tooltip: 'Mark all as read',
            onPressed: () async {
              await ref.read(alertsProvider.notifier).markAllAsRead();
            },
            icon: const Icon(Icons.done_all_rounded, color: Color(0xFF1C1C1E)),
          ),
          IconButton(
            tooltip: 'Refresh alerts',
            onPressed: isRefreshing
                ? null
                : () async {
              await ref
                  .read(alertsProvider.notifier)
                  .regenerateAlerts();
            },
            icon: const Icon(Icons.refresh, color: Color(0xFF1C1C1E)),
          ),
        ],
      ),
      body: alerts.when(
        loading: () => const AppLoadingState(
          showIcon: false,
          label: 'Loading your alerts',
        ),
        error: (Object error, StackTrace stackTrace) => AppErrorState(
          title: 'Could not load alerts',
          message: 'Check your connection and try again.',
          onAction: () {
            ref.invalidate(alertsProvider);
          },
        ),
        data: (List<Alert> items) {
          final int unreadCount =
              items.where((Alert alert) => !alert.isRead).length;

          if (items.isEmpty) {
            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(alertsProvider.notifier).regenerateAlerts(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  AppSpacing.xxxl,
                ),
                children: const <Widget>[
                  _AlertsHeader(unreadCount: 0, totalCount: 0),
                  SizedBox(height: AppSpacing.hero),
                  AppEmptyState(
                    icon: Icons.notifications_none_outlined,
                    title: 'All caught up!',
                    message: 'You have no alerts right now.',
                  ),
                ],
              ),
            );
          }

          // Build display items depending on filter selection and grouping
          final List<dynamic> displayItems = <dynamic>[];
          if (_selectedFilter == _AlertFilter.all) {
            final List<Alert> laundryAlerts = items
                .where((Alert a) => a.type == AlertType.laundry)
                .toList();
            final List<Alert> unusedAlerts = items
                .where((Alert a) => a.type == AlertType.unused)
                .toList();
            final List<Alert> otherAlerts = items
                .where(
                  (Alert a) =>
              a.type != AlertType.laundry &&
                  a.type != AlertType.unused,
            )
                .toList();

            if (laundryAlerts.isNotEmpty) {
              displayItems.add(
                _AlertGroupSummary(
                  type: AlertType.laundry,
                  count: laundryAlerts.length,
                  onTap: () => setState(() => _selectedFilter = _AlertFilter.laundry),
                ),
              );
            }
            if (unusedAlerts.isNotEmpty) {
              displayItems.add(
                _AlertGroupSummary(
                  type: AlertType.unused,
                  count: unusedAlerts.length,
                  onTap: () => setState(() => _selectedFilter = _AlertFilter.unused),
                ),
              );
            }
            displayItems.addAll(otherAlerts);
          } else {
            displayItems.addAll(
              items.where((Alert alert) => _selectedFilter.matches(alert)).toList(),
            );
          }

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(alertsProvider.notifier).regenerateAlerts(),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                AppSpacing.xxxl,
              ),
              itemCount: displayItems.isEmpty ? 2 : displayItems.length + 1,
              separatorBuilder: (BuildContext context, int index) =>
                  SizedBox(
                    height: index == 0 ? AppSpacing.lg : AppSpacing.md,
                  ),
              itemBuilder: (BuildContext context, int index) {
                if (index == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _AlertsHeader(
                        unreadCount: unreadCount,
                        totalCount: items.length,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _FilterChipsBar(
                        items: items,
                        selectedFilter: _selectedFilter,
                        onSelected: (_AlertFilter filter) {
                          setState(() => _selectedFilter = filter);
                        },
                      ),
                    ],
                  );
                }

                if (displayItems.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xl),
                    child: AppEmptyState(
                      icon: Icons.filter_list_off_outlined,
                      title: 'No ${_selectedFilter.label.toLowerCase()} alerts',
                      message: 'Switch filters above to view other updates.',
                    ),
                  );
                }

                final dynamic item = displayItems[index - 1];

                if (item is _AlertGroupSummary) {
                  return item;
                }

                final Alert alert = item as Alert;
                return AlertCard(
                  alert: alert,
                  onTap: () {
                    _handleAlertTap(context, ref, alert);
                  },
                  onDismiss: () async {
                    await _dismissAlert(context, ref, alert);
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  void _handleAlertTap(BuildContext context, WidgetRef ref, Alert alert) {
    final String? route = routeForAlert(alert);

    if (!alert.isRead) {
      unawaited(
        ref
            .read(alertsProvider.notifier)
            .markAsRead(alert.id)
            .catchError((Object error, StackTrace stackTrace) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Could not mark alert as read.'),
              ),
            );
          }
        }),
      );
    }

    if (route == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This alert target is no longer available.')),
      );
      return;
    }

    context.push(route);
  }

  Future<void> _dismissAlert(
      BuildContext context,
      WidgetRef ref,
      Alert alert,
      ) async {
    try {
      await ref.read(alertsProvider.notifier).dismissAlert(alert.id);
    } catch (_) {
      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not dismiss alert.')),
      );
    }
  }
}

class _AlertGroupSummary extends StatelessWidget {
  const _AlertGroupSummary({
    required this.type,
    required this.count,
    required this.onTap,
  });

  final AlertType type;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String title = type == AlertType.laundry
        ? '$count garments in laundry'
        : '$count unused garments';
    final String subtitle = type == AlertType.laundry
        ? 'Tap to view items requiring attention'
        : 'Tap to review items not worn recently';

    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDCE8CF),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Icon(
                    type == AlertType.laundry
                        ? Icons.local_laundry_service_outlined
                        : Icons.watch_later_outlined,
                    size: 18,
                    color: const Color(0xFF1C1C1E),
                  ),
                ],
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
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1C1C1E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF8E8E93),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF8E8E93),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipsBar extends StatelessWidget {
  const _FilterChipsBar({
    required this.items,
    required this.selectedFilter,
    required this.onSelected,
  });

  final List<Alert> items;
  final _AlertFilter selectedFilter;
  final ValueChanged<_AlertFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _AlertFilter.values.map((_AlertFilter filter) {
          final int count = items.where(filter.matches).length;
          final bool isSelected = selectedFilter == filter;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('${filter.label} ($count)'),
              selected: isSelected,
              onSelected: (_) => onSelected(filter),
              showCheckmark: false,
              selectedColor: const Color(0xFF4A5D4E),
              backgroundColor: Colors.white,
              side: BorderSide(
                color: isSelected
                    ? const Color(0xFF4A5D4E)
                    : const Color(0xFFE5E5EA),
              ),
              shape: const StadiumBorder(),
              labelStyle: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : const Color(0xFF1C1C1E),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _AlertsHeader extends StatelessWidget {
  const _AlertsHeader({required this.unreadCount, required this.totalCount});

  final int unreadCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final String subtitle = totalCount == 0
        ? 'No alerts'
        : unreadCount == 0
        ? 'All alerts read'
        : unreadCount == 1
        ? '1 unread alert'
        : '$unreadCount unread alerts';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              children: <Widget>[
                Positioned(
                  bottom: 2,
                  left: 2,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDCE8CF),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const Icon(
                  Icons.checkroom_outlined,
                  size: 38,
                  color: Color(0xFF1C1C1E),
                ),
              ],
            ),
          ),
        ),
        const Text(
          'Alerts',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: Color(0xFF1C1C1E),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF8E8E93),
          ),
        ),
      ],
    );
  }
}