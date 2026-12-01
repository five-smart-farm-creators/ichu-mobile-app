enum PlanningFailureCode {
  configuration,
  contextUnavailable,
  invalidRequest,
  unauthenticated,
  forbidden,
  network,
  serviceUnavailable,
  invalidResponse,
  unknown,
}

/// A stable failure category that never includes SDK or transport details.
final class PlanningFailure implements Exception {
  const PlanningFailure(this.code);

  final PlanningFailureCode code;

  @override
  String toString() => 'PlanningFailure(${code.name})';
}
