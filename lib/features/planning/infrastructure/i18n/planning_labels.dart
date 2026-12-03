import '../../../../shared/infrastructure/i18n/generated/app_localizations.dart';
import '../../domain/model/planning_reminder.dart';

/// Localized campaign kind for reminder text; an activity outside any campaign has its own label.
String planningCampaignKindLabel(
  AppLocalizations strings,
  PlanningCampaignKind? kind,
) => switch (kind) {
  PlanningCampaignKind.sanitary => strings.planningKindSanitary,
  PlanningCampaignKind.reproductive => strings.planningKindReproductive,
  null => strings.planningKindNone,
};
