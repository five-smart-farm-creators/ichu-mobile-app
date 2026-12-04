import '../model/planning_reminder.dart';

/// Reads the reminders due for the selected ranch; the server authorizes every call.
abstract interface class PlanningReminderRepository {
  bool get isConfigured;

  Future<List<PlanningReminder>> search(String ranchId, int leadDays);
}
