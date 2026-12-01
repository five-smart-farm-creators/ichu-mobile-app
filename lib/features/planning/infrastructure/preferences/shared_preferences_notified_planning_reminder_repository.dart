import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/notified_planning_reminder_repository.dart';

/// Stores announced activity IDs under one preferences key per ranch.
final class SharedPreferencesNotifiedPlanningReminderRepository
    implements NotifiedPlanningReminderRepository {
  SharedPreferencesNotifiedPlanningReminderRepository(this._preferences);

  static const _keyPrefix = 'ichu.notifiedPlanningReminders.v1';
  final SharedPreferencesAsync _preferences;

  @override
  Future<List<String>> read(String ranchId) async {
    final stored = await _preferences.getString(_key(ranchId));
    if (stored == null) return const [];
    try {
      return (jsonDecode(stored) as List<dynamic>).cast<String>().toList();
    } on FormatException {
      // A corrupt record must not silence reminders for the ranch permanently.
      return const [];
    }
  }

  @override
  Future<void> write(String ranchId, List<String> activityIds) =>
      _preferences.setString(_key(ranchId), jsonEncode(activityIds));

  String _key(String ranchId) => '$_keyPrefix.${ranchId.toLowerCase()}';
}
