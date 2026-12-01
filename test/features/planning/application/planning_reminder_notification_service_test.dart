import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ichu_mobile_app/features/iam/application/facades/authorized_ranch_session.dart';
import 'package:ichu_mobile_app/features/iam/application/services/auth_service.dart';
import 'package:ichu_mobile_app/features/iam/application/services/authentication_lifecycle.dart';
import 'package:ichu_mobile_app/features/iam/application/services/ranch_selection_service.dart';
import 'package:ichu_mobile_app/features/iam/domain/model/iam_account.dart';
import 'package:ichu_mobile_app/features/iam/domain/model/ranch_access.dart';
import 'package:ichu_mobile_app/features/planning/application/services/planning_reminder_notification_service.dart';
import 'package:ichu_mobile_app/features/planning/application/services/reminder_lead_days_service.dart';
import 'package:ichu_mobile_app/features/planning/domain/model/planning_reminder.dart';

import '../../../support/fake_iam_repositories.dart';
import '../../../support/fake_planning_reminder_notifier.dart';
import '../../../support/fake_planning_reminder_repository.dart';
import '../../../support/memory_notified_planning_reminder_repository.dart';
import '../../../support/memory_reminder_lead_days_repository.dart';

const String _ranchA = 'a1111111-1111-4111-8111-111111111111';
const String _ranchB = 'b2222222-2222-4222-8222-222222222222';
const String _accountId = 'e5555555-5555-4555-8555-555555555555';
const String _first = '10000000-0000-4000-8000-000000000001';
const String _second = '10000000-0000-4000-8000-000000000002';
const String _third = '10000000-0000-4000-8000-000000000003';
const _pollInterval = Duration(seconds: 30);
const _account = IamAccount(
  id: _accountId,
  email: 'user@example.test',
  role: AccountRole.ranchManager,
  status: 'Active',
);

void main() {
  _serviceTest('announces due reminders on the first poll', (
    tester,
    harness,
  ) async {
    harness.reminders.result = [_reminder(_first)];
    harness.createService();

    await harness.initializeAndSelect(_ranchA);
    await tester.pump();

    expect(harness.notifier.initialized, isTrue);
    expect(harness.reminders.requests.single, (ranchId: _ranchA, leadDays: 3));
    expect(_shownIds(harness), [_first]);
    expect(await harness.notified.read(_ranchA), [_first]);
  });

  _serviceTest('announces each activity once across polls', (
    tester,
    harness,
  ) async {
    harness.reminders.result = [_reminder(_first)];
    harness.createService();
    await harness.initializeAndSelect(_ranchA);
    await tester.pump();
    harness.reminders.result = [_reminder(_first), _reminder(_second)];

    await tester.pump(_pollInterval);
    await tester.pump(_pollInterval);

    expect(_shownIds(harness), [_first, _second]);
    expect(await harness.notified.read(_ranchA), [_first, _second]);
  });

  _serviceTest('does not announce remembered activities after a restart', (
    tester,
    harness,
  ) async {
    harness.reminders.result = [_reminder(_first)];
    final before = harness.createService();
    await harness.initializeAndSelect(_ranchA);
    await tester.pump();
    harness.reminders.result = [_reminder(_first), _reminder(_second)];
    await tester.pump(_pollInterval);
    before.dispose();

    harness.createService();
    await tester.pump();
    await tester.pump(_pollInterval);

    expect(_shownIds(harness), [_first, _second]);
  });

  _serviceTest(
    'retries the due reminders on the next tick after a failed poll',
    (tester, harness) async {
      harness.reminders.result = [_reminder(_first)];
      harness.createService();
      await harness.initializeAndSelect(_ranchA);
      await tester.pump();
      harness.reminders
        ..failure = StateError('synthetic network failure')
        ..result = [_reminder(_first), _reminder(_second)];

      await tester.pump(_pollInterval);
      expect(_shownIds(harness), [_first]);
      harness.reminders.failure = null;
      await tester.pump(_pollInterval);

      expect(_shownIds(harness), [_first, _second]);
    },
  );

  _serviceTest('leaves an activity unrecorded when showing it fails', (
    tester,
    harness,
  ) async {
    harness.notifier.showFailure = StateError('synthetic notification failure');
    harness.reminders.result = [_reminder(_first)];
    harness.createService();

    await harness.initializeAndSelect(_ranchA);
    await tester.pump();
    expect(harness.notifier.shown, isEmpty);
    expect(await harness.notified.read(_ranchA), isEmpty);

    harness.notifier.showFailure = null;
    await tester.pump(_pollInterval);

    expect(_shownIds(harness), [_first]);
    expect(await harness.notified.read(_ranchA), [_first]);
  });

  _serviceTest('polls only while the app is in the foreground', (
    tester,
    harness,
  ) async {
    harness.reminders.result = [_reminder(_first)];
    final service = harness.createService();
    await harness.initializeAndSelect(_ranchA);
    await tester.pump();
    service.setActive(false);
    harness.reminders.result = [_reminder(_first), _reminder(_second)];

    await tester.pump(_pollInterval * 2);
    expect(harness.reminders.calls, 1);
    service.setActive(true);
    await tester.pump();

    expect(_shownIds(harness), [_first, _second]);
  });

  _serviceTest('ignores a response that arrives after the ranch changed', (
    tester,
    harness,
  ) async {
    harness.reminders.result = [_reminder(_first)];
    harness.createService();
    await harness.initializeAndSelect(_ranchA);
    await tester.pump();
    final staleResponse = Completer<List<PlanningReminder>>();
    harness.reminders.completer = staleResponse;
    await tester.pump(_pollInterval);
    expect(harness.reminders.calls, 2);

    expect(harness.selection.select(_ranchB), isTrue);
    staleResponse.complete([_reminder(_second)]);
    await tester.pump();
    expect(_shownIds(harness), [_first]);

    harness.reminders
      ..completer = null
      ..result = [_reminder(_third)];
    await tester.pump(_pollInterval);

    expect(_shownIds(harness), [_first, _third]);
    expect(await harness.notified.read(_ranchB), [_third]);
    expect(await harness.notified.read(_ranchA), [_first]);
  });

  _serviceTest('uses the lead time selected before the next poll', (
    tester,
    harness,
  ) async {
    harness.reminders.result = const [];
    harness.createService();
    await harness.initializeAndSelect(_ranchA);
    await tester.pump();

    expect(await harness.leadDays.select(7), isTrue);
    await tester.pump(_pollInterval);

    expect(harness.reminders.requests.last, (ranchId: _ranchA, leadDays: 7));
  });

  _serviceTest('does not poll without a configured reminder repository', (
    tester,
    harness,
  ) async {
    harness.reminders.configured = false;
    harness.createService();

    await harness.initializeAndSelect(_ranchA);
    await tester.pump(_pollInterval * 2);

    expect(harness.reminders.calls, 0);
    expect(harness.notifier.initialized, isFalse);
  });
}

List<String> _shownIds(_Harness harness) =>
    harness.notifier.shown.map((reminder) => reminder.activityId).toList();

PlanningReminder _reminder(String activityId) => PlanningReminder(
  activityId: activityId,
  title: 'Vaccination round',
  campaignKind: PlanningCampaignKind.sanitary,
  scheduledAt: DateTime.utc(2027, 1, 5, 14, 30),
  pendingCattleCount: 4,
);

RanchAccess _ranch(String id) => RanchAccess(
  ranchId: id,
  scope: AccessScope.read,
  name: 'Ranch $id',
  region: 'Synthetic region',
  district: 'Synthetic district',
);

// The harness is disposed inside the body so the polling timer is cancelled
// before testWidgets checks for pending timers (tear-downs run after that check).
void _serviceTest(
  String description,
  Future<void> Function(WidgetTester tester, _Harness harness) body,
) {
  testWidgets(description, (tester) async {
    final harness = _Harness();
    try {
      await body(tester, harness);
    } finally {
      harness.dispose();
    }
  });
}

final class _Harness {
  _Harness()
    : identity = FakeAuthenticationRepository(),
      accounts = FakeAccountRepository(
        account: _account,
        ranches: [_ranch(_ranchA), _ranch(_ranchB)],
      ) {
    lifecycle = AuthenticationLifecycle(identity);
    auth = AuthService(authentication: lifecycle, accounts: accounts);
    selection = RanchSelectionService(session: auth);
    access = AuthorizedRanchSession(
      session: auth,
      selection: selection,
      authentication: identity,
    );
  }

  final FakeAuthenticationRepository identity;
  final FakeAccountRepository accounts;
  late final AuthenticationLifecycle lifecycle;
  late final AuthService auth;
  late final RanchSelectionService selection;
  late final AuthorizedRanchSession access;
  final reminders = FakePlanningReminderRepository();
  final notifier = FakePlanningReminderNotifier();
  final notified = MemoryNotifiedPlanningReminderRepository();
  final leadDays = ReminderLeadDaysService(MemoryReminderLeadDaysRepository());
  final services = <PlanningReminderNotificationService>[];

  PlanningReminderNotificationService createService() {
    final created = PlanningReminderNotificationService(
      access: access,
      reminders: reminders,
      notifier: notifier,
      notified: notified,
      leadDays: leadDays,
    );
    services.add(created);
    return created;
  }

  Future<void> initializeAndSelect(String ranchId) async {
    await auth.initialize();
    expect(selection.select(ranchId), isTrue);
  }

  void dispose() {
    for (final service in services) {
      service.dispose();
    }
    leadDays.dispose();
    access.dispose();
    selection.dispose();
    auth.dispose();
    lifecycle.dispose();
    unawaited(identity.close());
  }
}
