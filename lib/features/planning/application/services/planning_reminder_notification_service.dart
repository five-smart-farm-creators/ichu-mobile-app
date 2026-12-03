import 'dart:async';

import '../../../iam/application/facades/authorized_ranch_session.dart';
import '../../domain/model/planning_reminder.dart';
import '../../domain/repositories/notified_planning_reminder_repository.dart';
import '../../domain/repositories/planning_reminder_notifier.dart';
import '../../domain/repositories/planning_reminder_repository.dart';
import 'reminder_lead_days_service.dart';

/// Announces each planned activity once while the app is open and a ranch is selected.
/// Unlike alerts, the first poll announces too: a reminder due now must not be hidden by a restart.
final class PlanningReminderNotificationService {
  PlanningReminderNotificationService({
    required this._access,
    required this._reminders,
    required this._notifier,
    required this._notified,
    required this._leadDays,
  }) {
    _access.addListener(_onAccessChanged);
    _onAccessChanged();
  }

  static const _pollInterval = Duration(seconds: 30);
  // Bounds local storage; the oldest announcements are the least likely to still be due.
  static const _rememberedLimit = 200;

  final AuthorizedRanchSession _access;
  final PlanningReminderRepository _reminders;
  final PlanningReminderNotifier _notifier;
  final NotifiedPlanningReminderRepository _notified;
  final ReminderLeadDaysService _leadDays;
  ({String accountId, String ranchId})? _scope;
  Timer? _timer;
  bool _active = true;
  bool _polling = false;
  int _generation = 0;
  bool _disposed = false;

  /// Polling pauses in the background; reminders that come due meanwhile are announced on resume.
  void setActive(bool active) {
    if (_disposed || active == _active) return;
    _active = active;
    if (active) {
      _startPolling();
    } else {
      _stopPolling();
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _access.removeListener(_onAccessChanged);
    _stopPolling();
  }

  void _onAccessChanged() {
    if (_disposed) return;
    final context = _access.context;
    final next = context == null
        ? null
        : (accountId: context.accountId, ranchId: context.ranchId);
    // Revalidating the same account and ranch keeps the timer in place.
    if (next == _scope) return;
    _scope = next;
    _stopPolling();
    _startPolling();
  }

  void _startPolling() {
    if (_disposed ||
        !_active ||
        _scope == null ||
        _timer != null ||
        !_reminders.isConfigured) {
      return;
    }
    _timer = Timer.periodic(_pollInterval, (_) => unawaited(_poll()));
    unawaited(_poll());
  }

  void _stopPolling() {
    _timer?.cancel();
    _timer = null;
    // Responses to requests started before this point must never notify.
    ++_generation;
  }

  Future<void> _poll() async {
    final scope = _scope;
    if (_polling || scope == null) return;
    final generation = _generation;
    _polling = true;
    try {
      await _notifier.initialize();
      final due = await _reminders.search(scope.ranchId, _leadDays.current);
      final remembered = await _notified.read(scope.ranchId);
      if (!_isCurrent(generation)) return;
      final known = remembered.toSet();
      final announced = <String>[];
      for (final reminder in due) {
        final id = _idOf(reminder);
        if (!known.add(id)) continue;
        if (!_isCurrent(generation)) break;
        try {
          await _notifier.show(reminder);
          announced.add(id);
        } catch (_) {
          // A reminder that failed to show stays unrecorded, so the next tick retries it.
        }
      }
      if (announced.isNotEmpty) {
        await _remember(scope.ranchId, remembered, announced);
      }
    } catch (_) {
      // A failed tick changes nothing; the next tick starts again from stored state.
    } finally {
      _polling = false;
    }
  }

  Future<void> _remember(
    String ranchId,
    List<String> remembered,
    Iterable<String> added,
  ) {
    final ids = {...remembered, ...added}.toList();
    final bounded = ids.length > _rememberedLimit
        ? ids.sublist(ids.length - _rememberedLimit)
        : ids;
    return _notified.write(ranchId, bounded);
  }

  bool _isCurrent(int generation) =>
      !_disposed && _active && generation == _generation;

  // Lowercase IDs keep one activity from being announced twice when GUID casing differs.
  static String _idOf(PlanningReminder reminder) =>
      reminder.activityId.toLowerCase();
}
