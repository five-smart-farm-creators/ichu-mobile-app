import 'package:flutter/material.dart';

import '../../../../core/layout/adaptive_layout.dart';
import '../../../../core/layout/public_shell.dart';
import '../../../../shared/application/services/language_service.dart';
import '../../../../shared/infrastructure/i18n/generated/app_localizations.dart';
import '../../application/services/auth_service.dart';
import '../../application/services/ranch_selection_service.dart';
import '../../domain/model/iam_account.dart';
import '../widgets/auth_failure_notice.dart';

/// Shows validated account data and the optional session-only ranch selection.
final class SessionAccountPage extends StatelessWidget {
  const SessionAccountPage({
    super.key,
    required this.language,
    required this.authentication,
    required this.ranchSelection,
    required this.onOpenTerms,
    required this.onOpenProfile,
    required this.onOpenRanches,
    required this.onOpenAdvisories,
    this.onOpenAnimals,
    this.onOpenAlerts,
    this.onOpenEdgeAlerts,
    this.onOpenWaterers,
    this.onOpenFieldRecords,
    this.reminderSettings,
  });

  final LanguageService language;
  final AuthService authentication;
  final RanchSelectionService ranchSelection;
  final VoidCallback onOpenTerms;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenRanches;
  final VoidCallback onOpenAdvisories;
  final VoidCallback? onOpenAnimals;
  final VoidCallback? onOpenAlerts;
  final VoidCallback? onOpenEdgeAlerts;
  final VoidCallback? onOpenWaterers;
  final VoidCallback? onOpenFieldRecords;

  /// Feature-owned settings composed by the app shell, keeping this page free of other contexts.
  final Widget? reminderSettings;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([authentication, ranchSelection]),
    builder: (context, _) {
      final strings = AppLocalizations.of(context);
      final theme = Theme.of(context);
      final account = authentication.account;
      // Never retain a previously rendered account when validation is revoked.
      if (authentication.status != SessionStatus.authenticated ||
          account == null) {
        return PublicShell(
          language: language,
          child: Semantics(liveRegion: true, child: Text(strings.iamChecking)),
        );
      }
      final role = switch (account.role) {
        AccountRole.ranchManager => strings.iamRoleManager,
        AccountRole.veterinarian => strings.iamRoleVeterinarian,
        AccountRole.fieldOperator => strings.iamRoleOperator,
      };
      final menu = <Widget>[
        OutlinedButton.icon(
          key: const Key('account-ranches'),
          onPressed: ranchSelection.canSelect ? onOpenRanches : null,
          icon: const Icon(Icons.agriculture_outlined),
          label: Text(
            ranchSelection.selectedRanch == null
                ? strings.iamOpenRanches
                : strings.iamChangeRanch,
          ),
        ),
        if (account.role != AccountRole.fieldOperator)
          OutlinedButton.icon(
            key: const Key('account-advisories'),
            onPressed: onOpenAdvisories,
            icon: const Icon(Icons.medical_services_outlined),
            label: Text(strings.iamAdvisoryTitle),
          ),
        if (onOpenAnimals != null)
          OutlinedButton.icon(
            key: const Key('account-animals'),
            onPressed: ranchSelection.selectedRanch != null
                ? onOpenAnimals
                : null,
            icon: const Icon(Icons.pets_outlined),
            label: Text(strings.cattleTitle),
          ),
        if (onOpenAlerts != null)
          OutlinedButton.icon(
            key: const Key('account-alerts'),
            onPressed: ranchSelection.selectedRanch != null
                ? onOpenAlerts
                : null,
            icon: const Icon(Icons.notifications_active_outlined),
            label: Text(strings.alertTitle),
          ),
        if (onOpenEdgeAlerts != null)
          OutlinedButton.icon(
            key: const Key('account-edge-alerts'),
            onPressed: ranchSelection.selectedRanch != null
                ? onOpenEdgeAlerts
                : null,
            icon: const Icon(Icons.sensors_outlined),
            label: Text(strings.edgeAlertTitle),
          ),
        if (onOpenFieldRecords != null)
          OutlinedButton.icon(
            key: const Key('account-field-records'),
            onPressed: ranchSelection.selectedRanch != null
                ? onOpenFieldRecords
                : null,
            icon: const Icon(Icons.assignment_outlined),
            label: Text(strings.fieldRecordTitle),
          ),
        if (onOpenWaterers != null)
          OutlinedButton.icon(
            key: const Key('account-waterers'),
            onPressed: ranchSelection.selectedRanch != null
                ? onOpenWaterers
                : null,
            icon: const Icon(Icons.water_drop_outlined),
            label: Text(strings.watererTitle),
          ),
        if (account.role == AccountRole.veterinarian)
          OutlinedButton.icon(
            key: const Key('account-professional-profile'),
            onPressed: onOpenProfile,
            icon: const Icon(Icons.badge_outlined),
            label: Text(strings.iamProfessionalProfile),
          ),
      ];
      return PublicShell(
        language: language,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                strings.iamAccountTitle,
                style: theme.textTheme.headlineLarge,
              ),
            ),
            const SizedBox(height: 8),
            Text(strings.iamAccountLead),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.verified_user_outlined),
                    const SizedBox(height: 12),
                    Text(
                      strings.iamEmailVerified,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    Text(strings.iamEmail, style: theme.textTheme.labelLarge),
                    Text(account.email),
                    const SizedBox(height: 16),
                    Text(strings.iamRole, style: theme.textTheme.labelLarge),
                    Text(role),
                    const SizedBox(height: 16),
                    Text(
                      strings.iamAccountAccess,
                      style: theme.textTheme.labelLarge,
                    ),
                    Text(strings.iamAccountAuthorized),
                    const SizedBox(height: 16),
                    Text(strings.iamRanchCount(ranchSelection.ranches.length)),
                    if (ranchSelection.ranches.isEmpty)
                      Text(strings.iamNoRanches),
                  ],
                ),
              ),
            ),
            if (authentication.error != null)
              AuthFailureNotice(failure: authentication.error!),
            const SizedBox(height: 20),
            if (ranchSelection.selectedRanch case final selected?)
              Card(
                key: const Key('account-selected-ranch'),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        strings.iamSelectedRanch,
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(selected.name, style: theme.textTheme.titleMedium),
                      Text('${selected.region}, ${selected.district}'),
                    ],
                  ),
                ),
              )
            else
              Text(strings.iamNoRanchSelected),
            const SizedBox(height: 12),
            if (reminderSettings case final settings?) ...[
              settings,
              const SizedBox(height: 12),
            ],
            ..._accountMenu(context, menu),
            FilledButton.icon(
              key: const Key('account-sign-out'),
              onPressed: () => authentication.signOut(),
              icon: const Icon(Icons.logout),
              label: Text(strings.iamSignOut),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('account-refresh'),
              onPressed: () => authentication.refresh(),
              child: Text(strings.iamRefreshSession),
            ),
            TextButton(onPressed: onOpenTerms, child: Text(strings.termsTitle)),
          ],
        ),
      );
    },
  );

  // Two columns use the spare width on tablets; phones keep the single column.
  List<Widget> _accountMenu(BuildContext context, List<Widget> entries) {
    if (!useTwoPanes(context)) {
      return [
        for (final entry in entries) ...[entry, const SizedBox(height: 12)],
      ];
    }
    return [
      LayoutBuilder(
        builder: (_, constraints) {
          final itemWidth = (constraints.maxWidth - 12) / 2;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final entry in entries)
                SizedBox(width: itemWidth, child: entry),
            ],
          );
        },
      ),
      const SizedBox(height: 12),
    ];
  }
}
