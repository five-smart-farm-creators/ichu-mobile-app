import '../../domain/model/planning_failure.dart';
import '../../domain/model/planning_reminder.dart';
import '../../domain/repositories/planning_reminder_repository.dart';
import '../http/planning_api_client.dart';
import 'planning_reminder_mapping.dart';

/// REST adapter for the ranch planning reminders the backend authorizes.
final class RestPlanningReminderRepository
    implements PlanningReminderRepository {
  const RestPlanningReminderRepository({required this._api});

  static const _minLeadDays = 1;
  static const _maxLeadDays = 30;

  final PlanningApiClient? _api;

  @override
  bool get isConfigured => _api?.isConfigured ?? false;

  @override
  Future<List<PlanningReminder>> search(String ranchId, int leadDays) async {
    if (leadDays < _minLeadDays || leadDays > _maxLeadDays) {
      throw const PlanningFailure(PlanningFailureCode.invalidRequest);
    }
    final api = _api;
    if (api == null) {
      throw const PlanningFailure(PlanningFailureCode.configuration);
    }
    final payload = await api.reminders(ranchId, leadDays);
    return PlanningReminderMapping.fromPayload(payload);
  }
}
