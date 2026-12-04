/// Campaign kinds the backend reports; a planned activity outside a campaign reports none.
enum PlanningCampaignKind { sanitary, reproductive }

/// A planned activity that is due inside the lead window and still has animals pending.
final class PlanningReminder {
  const PlanningReminder({
    required this.activityId,
    required this.title,
    required this.campaignKind,
    required this.scheduledAt,
    required this.pendingCattleCount,
  });

  final String activityId;
  final String title;
  final PlanningCampaignKind? campaignKind;

  /// The UTC instant the activity is scheduled for.
  final DateTime scheduledAt;
  final int pendingCattleCount;
}
