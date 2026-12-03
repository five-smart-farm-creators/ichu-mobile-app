import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/reminder_lead_days_repository.dart';

/// Stores the lead time as one integer in the platform's non-sensitive preferences.
final class SharedPreferencesReminderLeadDaysRepository
    implements ReminderLeadDaysRepository {
  SharedPreferencesReminderLeadDaysRepository(this._preferences);

  static const _key = 'ichu.planningReminders.leadDays.v1';
  final SharedPreferencesAsync _preferences;

  @override
  Future<int?> read() => _preferences.getInt(_key);

  @override
  Future<void> save(int days) => _preferences.setInt(_key, days);
}
