import 'package:flutter/material.dart';

import '../../../../shared/infrastructure/i18n/generated/app_localizations.dart';
import '../../application/services/reminder_lead_days_service.dart';
import '../../domain/model/reminder_lead_days.dart';

/// Account card for choosing how far ahead planning reminders are announced.
final class ReminderSettingsCard extends StatelessWidget {
  const ReminderSettingsCard({super.key, required this.leadDays});

  final ReminderLeadDaysService leadDays;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      key: const Key('account-planning-reminders'),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: ListenableBuilder(
          listenable: leadDays,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.planningReminderSettingsTitle,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(strings.planningReminderSettingsLead),
              const SizedBox(height: 12),
              // Stacked rather than side by side, so large text never overflows a narrow card.
              Text(strings.planningLeadTimeLabel),
              const SizedBox(height: 4),
              DropdownButton<int>(
                key: const Key('reminder-lead-days'),
                isExpanded: true,
                value: leadDays.current,
                items: [
                  for (final days in reminderLeadDayOptions)
                    DropdownMenuItem<int>(
                      value: days,
                      child: Text(strings.planningLeadTimeDays(days)),
                    ),
                ],
                onChanged: (days) async {
                  if (days == null) return;
                  final saved = await leadDays.select(days);
                  if (!saved && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(strings.planningLeadTimeSaveFailed),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
