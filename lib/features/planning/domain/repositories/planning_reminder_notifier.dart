import '../model/planning_reminder.dart';

/// Port for announcing planning reminders on the device; platform details stay in infrastructure.
abstract interface class PlanningReminderNotifier {
  /// Prepares the platform plugin and asks for permission; calls after the first are no-ops.
  Future<void> initialize();

  Future<void> show(PlanningReminder reminder);
}
