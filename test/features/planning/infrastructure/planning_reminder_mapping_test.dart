import 'package:flutter_test/flutter_test.dart';
import 'package:ichu_mobile_app/features/planning/domain/model/planning_failure.dart';
import 'package:ichu_mobile_app/features/planning/domain/model/planning_reminder.dart';
import 'package:ichu_mobile_app/features/planning/infrastructure/repositories/planning_reminder_mapping.dart';

const _activityId = '10000000-0000-4000-8000-000000000001';

void main() {
  test('maps every contract field and keeps the server order', () {
    final reminders = PlanningReminderMapping.fromPayload([
      _entry(
        activityId: '10000000-0000-4000-8000-000000000001',
        scheduledAt: '2027-01-05T14:30:00Z',
        pendingCattleCount: 4,
      ),
      _entry(
        activityId: '10000000-0000-4000-8000-000000000002',
        campaignKind: null,
        scheduledAt: '2027-01-06T08:00:00-05:00',
        pendingCattleCount: 1,
      ),
    ]);

    expect(reminders.map((reminder) => reminder.activityId), [
      '10000000-0000-4000-8000-000000000001',
      '10000000-0000-4000-8000-000000000002',
    ]);
    final first = reminders.first;
    expect(first.title, 'Vaccination round');
    expect(first.campaignKind, PlanningCampaignKind.sanitary);
    expect(first.scheduledAt, DateTime.utc(2027, 1, 5, 14, 30));
    expect(first.pendingCattleCount, 4);
    expect(reminders.last.campaignKind, isNull);
    // The offset is converted, so the instant matches 13:00 UTC.
    expect(reminders.last.scheduledAt, DateTime.utc(2027, 1, 6, 13));
    expect(reminders.last.scheduledAt.isUtc, isTrue);
  });

  test('maps reproductive campaigns', () {
    final reminders = PlanningReminderMapping.fromPayload([
      _entry(campaignKind: 'Reproductive'),
    ]);

    expect(reminders.single.campaignKind, PlanningCampaignKind.reproductive);
  });

  test('returns an empty list for an empty array', () {
    expect(PlanningReminderMapping.fromPayload(<Object?>[]), isEmpty);
  });

  test('rejects a payload that is not an array', () {
    _expectRejected(<String, dynamic>{'items': <Object?>[]});
  });

  test('rejects an unknown campaign kind', () {
    _expectRejected([_entry(campaignKind: 'Nutrition')]);
  });

  test('rejects a timestamp without an explicit offset', () {
    _expectRejected([_entry(scheduledAt: '2027-01-05T14:30:00')]);
  });

  test('rejects a negative pending animal count', () {
    _expectRejected([_entry(pendingCattleCount: -1)]);
  });

  test('rejects an entry without an activity ID or title', () {
    _expectRejected([_entry(activityId: '  ')]);
    _expectRejected([_entry(title: null)]);
  });
}

Map<String, dynamic> _entry({
  Object? activityId = _activityId,
  Object? title = 'Vaccination round',
  Object? campaignKind = 'Sanitary',
  Object? scheduledAt = '2027-01-05T14:30:00Z',
  Object? pendingCattleCount = 4,
}) => <String, dynamic>{
  'activityId': activityId,
  'title': title,
  'campaignId': '20000000-0000-4000-8000-000000000001',
  'campaignKind': campaignKind,
  'scheduledAt': scheduledAt,
  'pendingCattleCount': pendingCattleCount,
};

void _expectRejected(Object? payload) => expect(
  () => PlanningReminderMapping.fromPayload(payload),
  throwsA(
    isA<PlanningFailure>().having(
      (failure) => failure.code,
      'code',
      PlanningFailureCode.invalidResponse,
    ),
  ),
);
