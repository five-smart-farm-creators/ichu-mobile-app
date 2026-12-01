import '../../domain/model/planning_failure.dart';
import '../../domain/model/planning_reminder.dart';

/// Maps the reminder contract strictly; a malformed entry fails the whole response.
abstract final class PlanningReminderMapping {
  static List<PlanningReminder> fromPayload(Object? payload) {
    if (payload is! List<dynamic>) throw _invalid();
    return [for (final entry in payload) _reminder(entry)];
  }

  static PlanningReminder _reminder(Object? entry) {
    if (entry is! Map<String, dynamic>) throw _invalid();
    final activityId = entry['activityId'];
    final title = entry['title'];
    final pendingCattleCount = entry['pendingCattleCount'];
    if (activityId is! String ||
        activityId.trim().isEmpty ||
        title is! String ||
        title.trim().isEmpty ||
        pendingCattleCount is! int ||
        pendingCattleCount < 0) {
      throw _invalid();
    }
    return PlanningReminder(
      activityId: activityId,
      title: title,
      campaignKind: _campaignKind(entry['campaignKind']),
      scheduledAt: _instant(entry['scheduledAt']),
      pendingCattleCount: pendingCattleCount,
    );
  }

  static PlanningCampaignKind? _campaignKind(Object? value) => switch (value) {
    null => null,
    'Sanitary' => PlanningCampaignKind.sanitary,
    'Reproductive' => PlanningCampaignKind.reproductive,
    _ => throw _invalid(),
  };

  // Requires an explicit offset so a local-time value is never shifted silently.
  static DateTime _instant(Object? value) {
    if (value is! String) throw _invalid();
    final parsed = DateTime.tryParse(value);
    if (parsed == null || !_hasOffset(value)) throw _invalid();
    return parsed.toUtc();
  }

  static bool _hasOffset(String value) =>
      value.endsWith('Z') || RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(value);

  static PlanningFailure _invalid() =>
      const PlanningFailure(PlanningFailureCode.invalidResponse);
}
