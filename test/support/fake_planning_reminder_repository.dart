import 'dart:async';

import 'package:ichu_mobile_app/features/planning/domain/model/planning_reminder.dart';
import 'package:ichu_mobile_app/features/planning/domain/repositories/planning_reminder_repository.dart';

/// Scripted reminder reads; no HTTP client or identity token is involved.
final class FakePlanningReminderRepository
    implements PlanningReminderRepository {
  bool configured = true;
  List<PlanningReminder> result = const [];
  Object? failure;
  Completer<List<PlanningReminder>>? completer;
  final requests = <({String ranchId, int leadDays})>[];

  int get calls => requests.length;

  @override
  bool get isConfigured => configured;

  @override
  Future<List<PlanningReminder>> search(String ranchId, int leadDays) {
    requests.add((ranchId: ranchId, leadDays: leadDays));
    final pending = completer;
    if (pending != null) return pending.future;
    final error = failure;
    if (error != null) return Future<List<PlanningReminder>>.error(error);
    return Future<List<PlanningReminder>>.value(result);
  }
}
