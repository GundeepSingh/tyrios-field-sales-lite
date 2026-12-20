import 'dart:convert';
import 'dart:math';

import 'mock_api_store.dart';
import 'mock_jwt.dart';
import 'mock_models.dart';

/// In-memory TYRIOS API. Dio talks to this through [MockApiInterceptor].
class MockApi {
  MockApi({
    MockApiStore? store,
    MockJwt? jwt,
    Random? random,
    DateTime Function()? clock,
    this.failureRate = 0.1,
    this.accessTokenTtl = const Duration(seconds: 60),
    this.refreshTokenTtl = const Duration(minutes: 3),
    this.pageSize = 20,
  }) : _store = store ?? MockApiStore(),
       _jwt = jwt ?? const MockJwt(),
       _random = random ?? Random(),
       _clock = clock ?? DateTime.now;

  final MockApiStore _store;
  final MockJwt _jwt;
  final Random _random;
  final DateTime Function() _clock;
  final double failureRate;
  final Duration accessTokenTtl;
  final Duration refreshTokenTtl;
  final int pageSize;

  MockApiStore get store => _store;

  MockResponse handle({
    required String method,
    required String path,
    Map<String, dynamic>? query,
    Object? body,
    String? authorization,
  }) {
    if (_random.nextDouble() < failureRate) {
      return const MockResponse(
        statusCode: 500,
        body: {'message': 'Temporary failure'},
      );
    }

    final normalizedPath = _normalizePath(path);
    final verb = method.toUpperCase();
    final payload = _asMap(body);
    final params = query ?? const <String, dynamic>{};

    if (verb == 'POST' && normalizedPath == '/auth/token') {
      return _login(payload);
    }
    if (verb == 'POST' && normalizedPath == '/auth/refresh') {
      return _refresh(payload);
    }
    if (verb == 'GET' && normalizedPath == '/leads') {
      return _listLeads(authorization, params);
    }
    if (verb == 'POST' && normalizedPath == '/leads') {
      return _createLead(authorization, payload);
    }

    final leadId = _leadIdFromPath(normalizedPath);
    if (verb == 'PATCH' && leadId != null) {
      return _updateLead(authorization, leadId, payload);
    }
    if (verb == 'DELETE' && leadId != null) {
      return _deleteLead(authorization, leadId);
    }

    return const MockResponse(statusCode: 404, body: {'message': 'Not found'});
  }

  MockResponse _login(Map<String, dynamic> body) {
    final email = body['email'] as String?;
    final password = body['password'] as String?;
    final user = email == null ? null : _store.usersByEmail[email];
    if (user == null || user.password != password) {
      return const MockResponse(
        statusCode: 401,
        body: {'message': 'Invalid credentials'},
      );
    }
    return MockResponse(statusCode: 200, body: _issueTokens(user));
  }

  MockResponse _refresh(Map<String, dynamic> body) {
    final refreshToken = body['refreshToken'] as String?;
    final grant = refreshToken == null
        ? null
        : _store.refreshTokens[refreshToken];
    if (grant == null || grant.isExpired(_clock())) {
      if (refreshToken != null) {
        _store.refreshTokens.remove(refreshToken);
      }
      return const MockResponse(
        statusCode: 401,
        body: {'message': 'Invalid refresh token'},
      );
    }

    _store.refreshTokens.remove(refreshToken);
    return MockResponse(statusCode: 200, body: _issueTokens(grant.user));
  }

  MockResponse _listLeads(String? authorization, Map<String, dynamic> query) {
    final user = _authenticate(authorization);
    if (user == null) {
      return _unauthorized;
    }

    final page = int.tryParse('${query['page'] ?? 1}') ?? 1;
    if (page < 1) {
      return const MockResponse(
        statusCode: 400,
        body: {'message': 'page must be >= 1'},
      );
    }

    final search = (query['q'] as String? ?? '').trim().toLowerCase();
    final visible = _store.leadsById.values.where((lead) {
      if (!user.isManager && lead.assignedTo != user.id) {
        return false;
      }
      if (search.isEmpty) {
        return true;
      }
      return lead.name.toLowerCase().contains(search);
    }).toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final start = (page - 1) * pageSize;
    final items = start >= visible.length
        ? const <MockLead>[]
        : visible.sublist(start, min(start + pageSize, visible.length));

    return MockResponse(
      statusCode: 200,
      body: {
        'items': items.map((lead) => lead.toJson()).toList(),
        'page': page,
        'pageSize': pageSize,
        'total': visible.length,
      },
    );
  }

  MockResponse _createLead(String? authorization, Map<String, dynamic> body) {
    final user = _authenticate(authorization);
    if (user == null) {
      return _unauthorized;
    }

    final id = body['id'] as String?;
    if (id == null || id.isEmpty) {
      return const MockResponse(
        statusCode: 400,
        body: {'message': 'Client id is required'},
      );
    }

    final existing = _store.leadsById[id];
    if (existing != null) {
      return MockResponse(statusCode: 200, body: existing.toJson());
    }

    final status = body['status'] as String? ?? 'new';
    if (_isClosedStatus(status) && !user.isManager) {
      return _forbiddenStatus;
    }

    final lead = MockLead(
      id: id,
      name: body['name'] as String? ?? '',
      company: body['company'] as String? ?? '',
      phone: body['phone'] as String? ?? '',
      status: status,
      assignedTo: user.isManager
          ? (body['assignedTo'] as String? ?? user.id)
          : user.id,
      version: 1,
      updatedAt: _clock().toUtc(),
    );
    _store.leadsById[id] = lead;
    return MockResponse(statusCode: 201, body: lead.toJson());
  }

  MockResponse _updateLead(
    String? authorization,
    String id,
    Map<String, dynamic> body,
  ) {
    final user = _authenticate(authorization);
    if (user == null) {
      return _unauthorized;
    }

    final existing = _store.leadsById[id];
    if (existing == null) {
      return const MockResponse(
        statusCode: 404,
        body: {'message': 'Lead not found'},
      );
    }
    if (!user.isManager && existing.assignedTo != user.id) {
      return const MockResponse(
        statusCode: 403,
        body: {'message': 'Forbidden'},
      );
    }

    final nextStatus = body['status'] as String? ?? existing.status;
    if (_isClosedStatus(nextStatus) &&
        nextStatus != existing.status &&
        !user.isManager) {
      return _forbiddenStatus;
    }

    final version = _asInt(body['version']);
    if (version == null || version != existing.version) {
      return MockResponse(
        statusCode: 409,
        body: {'message': 'Stale version', 'lead': existing.toJson()},
      );
    }

    final updated = existing.copyWith(
      name: body['name'] as String? ?? existing.name,
      company: body['company'] as String? ?? existing.company,
      phone: body['phone'] as String? ?? existing.phone,
      status: nextStatus,
      version: existing.version + 1,
      updatedAt: _clock().toUtc(),
    );
    _store.leadsById[id] = updated;
    return MockResponse(statusCode: 200, body: updated.toJson());
  }

  MockResponse _deleteLead(String? authorization, String id) {
    final user = _authenticate(authorization);
    if (user == null) {
      return _unauthorized;
    }

    final existing = _store.leadsById[id];
    if (existing == null) {
      return const MockResponse(statusCode: 204, body: {});
    }
    if (!user.isManager && existing.assignedTo != user.id) {
      return const MockResponse(
        statusCode: 403,
        body: {'message': 'Forbidden'},
      );
    }

    _store.leadsById.remove(id);
    return const MockResponse(statusCode: 204, body: {});
  }

  Map<String, dynamic> _issueTokens(MockUser user) {
    final now = _clock().toUtc();
    final accessToken = _jwt.encode({
      'sub': user.id,
      'email': user.email,
      'role': user.role,
      'iat': now.millisecondsSinceEpoch ~/ 1000,
      'jti': '${now.microsecondsSinceEpoch}-${_random.nextInt(1 << 32)}',
      'exp': now.add(accessTokenTtl).millisecondsSinceEpoch ~/ 1000,
    });
    final refreshToken =
        'refresh-${user.id}-${now.microsecondsSinceEpoch}-${_random.nextInt(1 << 32)}';
    _store.refreshTokens[refreshToken] = MockRefreshGrant(
      user: user,
      expiresAt: now.add(refreshTokenTtl),
    );
    return {'accessToken': accessToken, 'refreshToken': refreshToken};
  }

  MockUser? _authenticate(String? authorization) {
    if (authorization == null || !authorization.startsWith('Bearer ')) {
      return null;
    }

    final payload = _jwt.decode(authorization.substring(7));
    if (payload == null) {
      return null;
    }

    final exp = _asInt(payload['exp']);
    final nowSeconds = _clock().toUtc().millisecondsSinceEpoch ~/ 1000;
    if (exp == null || nowSeconds >= exp) {
      return null;
    }

    final email = payload['email'] as String?;
    return email == null ? null : _store.usersByEmail[email];
  }

  String _normalizePath(String path) {
    var normalized = path;
    if (normalized.startsWith('http://') || normalized.startsWith('https://')) {
      normalized = Uri.parse(normalized).path;
    }
    if (!normalized.startsWith('/')) {
      normalized = '/$normalized';
    }
    if (normalized.length > 1 && normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  String? _leadIdFromPath(String path) {
    final match = RegExp(r'^/leads/([^/]+)$').firstMatch(path);
    return match?.group(1);
  }

  Map<String, dynamic> _asMap(Object? body) {
    if (body is Map<String, dynamic>) {
      return body;
    }
    if (body is Map) {
      return body.map((key, value) => MapEntry('$key', value));
    }
    if (body is String && body.isNotEmpty) {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    }
    return <String, dynamic>{};
  }

  int? _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  bool _isClosedStatus(String status) => status == 'won' || status == 'lost';

  static const _unauthorized = MockResponse(
    statusCode: 401,
    body: {'message': 'Unauthorized'},
  );

  static const _forbiddenStatus = MockResponse(
    statusCode: 403,
    body: {
      'message':
          'Only managers are allowed to set status won/lost. Please login as a manager',
    },
  );
}
