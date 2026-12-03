import 'package:ichu_mobile_app/features/planning/domain/repositories/reminder_lead_days_repository.dart';

/// In-memory test fixture; production storage uses the platform preferences adapter.
final class MemoryReminderLeadDaysRepository
    implements ReminderLeadDaysRepository {
  MemoryReminderLeadDaysRepository({this.saved});

  int? saved;
  bool failSaves = false;

  @override
  Future<int?> read() async => saved;

  @override
  Future<void> save(int days) async {
    if (failSaves) throw StateError('synthetic preference failure');
    saved = days;
  }
}
