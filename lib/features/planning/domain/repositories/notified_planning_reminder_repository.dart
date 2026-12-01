/// Remembers which planned activities were already announced, separately for each ranch.
abstract interface class NotifiedPlanningReminderRepository {
  /// Returns the stored activity IDs, oldest first.
  Future<List<String>> read(String ranchId);

  Future<void> write(String ranchId, List<String> activityIds);
}
