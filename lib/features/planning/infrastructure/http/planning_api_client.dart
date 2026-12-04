import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../iam/application/facades/authorized_ranch_session.dart';
import '../../domain/model/planning_failure.dart';

/// Sends authorized ranch-scoped planning requests with a fresh identity token per call.
final class PlanningApiClient {
  PlanningApiClient({
    required this._baseUri,
    required this._client,
    required this._session,
    this._timeout = const Duration(seconds: 15),
  });

  static const _maxResponseBytes = 1024 * 1024;
  static final _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  final Uri _baseUri;
  final http.Client _client;
  final AuthorizedRanchSession _session;
  final Duration _timeout;

  bool get isConfigured => _session.isConfigured;

  /// Returns the decoded reminder list for the selected ranch and lead window.
  Future<Object?> reminders(String ranchId, int leadDays) async {
    if (!_uuidPattern.hasMatch(ranchId)) {
      throw const PlanningFailure(PlanningFailureCode.contextUnavailable);
    }
    final context = _requireContext(ranchId);
    final uri = _baseUri.replace(
      path: '${_baseUri.path}/ranches/$ranchId/planning-reminders',
      queryParameters: <String, String>{'leadDays': '$leadDays'},
    );
    final token = await _tokenFor(context);
    _ensureCurrent(context);

    final request = http.Request('GET', uri)
      ..followRedirects = false
      ..headers['Authorization'] = 'Bearer $token'
      ..headers['Accept'] = 'application/json';
    final response = await _send(request);
    _ensureCurrent(context);
    if (response.statusCode != 200) {
      throw _failureForStatus(response.statusCode);
    }
    if (response.bodyBytes.length > _maxResponseBytes) {
      throw const PlanningFailure(PlanningFailureCode.invalidResponse);
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const PlanningFailure(PlanningFailureCode.invalidResponse);
    }
  }

  AuthorizedRanchContext _requireContext(String ranchId) {
    if (!_session.isConfigured) {
      throw const PlanningFailure(PlanningFailureCode.configuration);
    }
    final context = _session.context;
    if (context == null ||
        context.ranchId.toLowerCase() != ranchId.toLowerCase()) {
      throw const PlanningFailure(PlanningFailureCode.contextUnavailable);
    }
    return context;
  }

  void _ensureCurrent(AuthorizedRanchContext context) {
    if (!_session.isCurrent(context)) {
      throw const PlanningFailure(PlanningFailureCode.contextUnavailable);
    }
  }

  Future<String> _tokenFor(AuthorizedRanchContext context) async {
    try {
      return await _session.idTokenFor(context);
    } on RanchSessionFailure catch (failure) {
      throw PlanningFailure(switch (failure.code) {
        RanchSessionFailureCode.configuration =>
          PlanningFailureCode.configuration,
        RanchSessionFailureCode.unavailable =>
          PlanningFailureCode.contextUnavailable,
        RanchSessionFailureCode.network => PlanningFailureCode.network,
        RanchSessionFailureCode.serviceUnavailable =>
          PlanningFailureCode.serviceUnavailable,
      });
    }
  }

  Future<http.Response> _send(http.Request request) async {
    try {
      final streamed = await _client.send(request).timeout(_timeout);
      return await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException {
      throw const PlanningFailure(PlanningFailureCode.network);
    } on http.ClientException {
      throw const PlanningFailure(PlanningFailureCode.network);
    } on IOException {
      throw const PlanningFailure(PlanningFailureCode.network);
    } catch (_) {
      throw const PlanningFailure(PlanningFailureCode.unknown);
    }
  }

  static PlanningFailure _failureForStatus(int statusCode) =>
      PlanningFailure(switch (statusCode) {
        400 => PlanningFailureCode.invalidRequest,
        401 => PlanningFailureCode.unauthenticated,
        403 => PlanningFailureCode.forbidden,
        429 => PlanningFailureCode.serviceUnavailable,
        >= 500 && <= 599 => PlanningFailureCode.serviceUnavailable,
        _ => PlanningFailureCode.unknown,
      });
}
