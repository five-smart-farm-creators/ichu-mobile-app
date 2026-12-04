/// Stores the non-sensitive reminder lead time; never session or identity data.
abstract interface class ReminderLeadDaysRepository {
  Future<int?> read();

  Future<void> save(int days);
}
