import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ichu_mobile_app/features/planning/application/services/reminder_lead_days_service.dart';
import 'package:ichu_mobile_app/features/planning/presentation/widgets/reminder_settings_card.dart';
import 'package:ichu_mobile_app/shared/infrastructure/i18n/generated/app_localizations.dart';

import '../../../support/memory_reminder_lead_days_repository.dart';

final _selector = find.byKey(const Key('reminder-lead-days'));

void main() {
  testWidgets('shows the stored lead time after initialization', (
    tester,
  ) async {
    final service = ReminderLeadDaysService(
      MemoryReminderLeadDaysRepository(saved: 14),
    );
    addTearDown(service.dispose);
    await service.initialize();

    await tester.pumpWidget(_host(service));

    expect(find.text('14 days'), findsOneWidget);
  });

  testWidgets('saves a newly selected lead time', (tester) async {
    final repository = MemoryReminderLeadDaysRepository();
    final service = ReminderLeadDaysService(repository);
    addTearDown(service.dispose);
    await tester.pumpWidget(_host(service));
    expect(find.text('3 days'), findsOneWidget);

    await tester.tap(_selector);
    await tester.pumpAndSettle();
    await tester.tap(find.text('7 days').last);
    await tester.pumpAndSettle();

    expect(service.current, 7);
    expect(repository.saved, 7);
    expect(find.text('7 days'), findsOneWidget);
  });

  testWidgets('keeps the selection and reports when saving fails', (
    tester,
  ) async {
    final repository = MemoryReminderLeadDaysRepository()..failSaves = true;
    final service = ReminderLeadDaysService(repository);
    addTearDown(service.dispose);
    await tester.pumpWidget(_host(service));

    await tester.tap(_selector);
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 day').last);
    await tester.pumpAndSettle();

    expect(service.current, 1);
    expect(repository.saved, isNull);
    expect(
      find.text(
        'The lead time changed for this session, but could not be saved on this device.',
      ),
      findsOneWidget,
    );
  });
}

Widget _host(ReminderLeadDaysService service) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: ListView(children: [ReminderSettingsCard(leadDays: service)]),
  ),
);
