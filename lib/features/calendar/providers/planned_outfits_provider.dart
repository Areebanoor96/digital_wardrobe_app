import 'dart:async';
import 'dart:convert';

import 'package:digital_wardrobe_app/core/providers/app_providers.dart';
import 'package:digital_wardrobe_app/data/models/family_member.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Normalizes [date] to local year-month-day, stripping any time-of-day.
DateTime normalizeCalendarDate(DateTime date) =>
    DateTime(date.year, date.month, date.day);

/// Formats [date] as `YYYY-MM-DD` for map keys and persistence.
String calendarDateKey(DateTime date) {
  final DateTime d = normalizeCalendarDate(date);
  return '${d.year}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

/// Persists outfit IDs planned/scheduled for future or current calendar dates,
/// scoped to the active [selectedFamilyMemberProvider].
class PlannedOutfitsNotifier
    extends AsyncNotifier<Map<String, List<String>>> {
  String get _storageKey {
    final FamilyMember? member = ref.read(selectedFamilyMemberProvider);
    final String suffix = member != null ? '_${member.id}' : '';
    return 'planned_outfit_ids$suffix';
  }

  @override
  FutureOr<Map<String, List<String>>> build() async {
    ref.watch(selectedFamilyMemberProvider);
    return _readFromDisk();
  }

  Future<Map<String, List<String>>> _readFromDisk() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) {
        return const <String, List<String>>{};
      }
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return const <String, List<String>>{};
      }
      final Map<String, List<String>> result = <String, List<String>>{};
      decoded.forEach((dynamic key, dynamic value) {
        if (key is String && value is List) {
          final List<String> ids = value.whereType<String>().toList();
          if (ids.isNotEmpty) {
            result[key] = ids;
          }
        }
      });
      return result;
    } catch (_) {
      return const <String, List<String>>{};
    }
  }

  Future<void> _writeToDisk(Map<String, List<String>> data) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(data));
    } catch (_) {
      // Ignore disk errors in environments without SharedPreferences plugin.
    }
  }

  /// Assigns [outfitId] to [date] without creating duplicates on that date.
  Future<void> assignOutfit({
    required DateTime date,
    required String outfitId,
  }) async {
    final String key = calendarDateKey(date);
    final Map<String, List<String>> current =
        state.valueOrNull ?? const <String, List<String>>{};
    final Map<String, List<String>> updated = <String, List<String>>{
      for (final MapEntry<String, List<String>> entry in current.entries)
        entry.key: List<String>.from(entry.value),
    };
    final List<String> dayIds = updated.putIfAbsent(key, () => <String>[]);
    if (!dayIds.contains(outfitId)) {
      dayIds.add(outfitId);
    }

    state = AsyncData<Map<String, List<String>>>(updated);
    await _writeToDisk(updated);
  }

  /// Removes [outfitId] from [date].
  Future<void> removeOutfit({
    required DateTime date,
    required String outfitId,
  }) async {
    final String key = calendarDateKey(date);
    final Map<String, List<String>> current =
        state.valueOrNull ?? const <String, List<String>>{};
    if (!current.containsKey(key)) {
      return;
    }

    final Map<String, List<String>> updated = <String, List<String>>{
      for (final MapEntry<String, List<String>> entry in current.entries)
        entry.key: List<String>.from(entry.value),
    };
    final List<String>? dayIds = updated[key];
    if (dayIds == null) {
      return;
    }
    dayIds.remove(outfitId);
    if (dayIds.isEmpty) {
      updated.remove(key);
    }

    state = AsyncData<Map<String, List<String>>>(updated);
    await _writeToDisk(updated);
  }
}

final AsyncNotifierProvider<PlannedOutfitsNotifier, Map<String, List<String>>>
plannedOutfitsProvider =
    AsyncNotifierProvider<PlannedOutfitsNotifier, Map<String, List<String>>>(
      PlannedOutfitsNotifier.new,
    );
