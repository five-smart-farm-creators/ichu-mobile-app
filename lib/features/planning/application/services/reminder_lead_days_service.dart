import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/model/reminder_lead_days.dart';
import '../../domain/repositories/reminder_lead_days_repository.dart';

/// Holds the account's reminder lead time for the notification service and settings UI.
final class ReminderLeadDaysService extends ChangeNotifier {
  ReminderLeadDaysService(this._preferences);

  final ReminderLeadDaysRepository _preferences;
  int _current = defaultReminderLeadDays;
  bool _disposed = false;

  int get current => _current;

  /// A broken preference store must not stop the app from opening.
  Future<void> initialize() async {
    try {
      final saved = await _preferences.read().timeout(
        const Duration(seconds: 3),
      );
      if (_disposed ||
          saved == null ||
          !reminderLeadDayOptions.contains(saved)) {
        return;
      }
      _current = saved;
      notifyListeners();
    } catch (_) {
      // The default lead time keeps reminders working without a stored value.
    }
  }

  /// Returns false when the new lead time applies now but could not be persisted.
  Future<bool> select(int days) async {
    if (_disposed || !reminderLeadDayOptions.contains(days)) return false;
    if (days == _current) return true;
    _current = days;
    notifyListeners();
    try {
      await _preferences.save(days).timeout(const Duration(seconds: 3));
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
