import 'package:ichu_mobile_app/features/planning/domain/repositories/notified_planning_reminder_repository.dart';

/// In-memory test fixture; production storage uses the platform preferences adapter.
final class MemoryNotifiedPlanningReminderRepository
    implements NotifiedPlanningReminderRepository {
  final Map<String, List<String>> _ids = <String, List<String>>{};

  @override
  Future<List<String>> read(String ranchId) async =>
      List<String>.of(_ids[ranchId] ?? const <String>[]);

  @override
  Future<void> write(String ranchId, List<String> activityIds) async {
    _ids[ranchId] = List<String>.of(activityIds);
  }
}
