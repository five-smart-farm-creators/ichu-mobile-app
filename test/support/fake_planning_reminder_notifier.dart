import 'package:ichu_mobile_app/features/planning/domain/model/planning_reminder.dart';
import 'package:ichu_mobile_app/features/planning/domain/repositories/planning_reminder_notifier.dart';

/// Records what the device would have announced; no platform plugin is involved.
final class FakePlanningReminderNotifier implements PlanningReminderNotifier {
  bool initialized = false;
  Object? showFailure;
  final shown = <PlanningReminder>[];

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<void> show(PlanningReminder reminder) async {
    final failure = showFailure;
    if (failure != null) throw failure;
    shown.add(reminder);
  }
}
