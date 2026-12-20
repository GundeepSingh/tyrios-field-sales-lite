import 'dart:convert';
import 'dart:math';

/// In-memory TYRIOS API used until a real backend exists.
class MockApi {
  MockApi({
    Random? random,
    DateTime Function()? clock,
    this.failureRate = 0.1,
    this.accessTokenTtl = const Duration(seconds: 60),
  }) : _random = random ?? Random(),
       _clock = clock ?? DateTime.now {
    _seed();
  }

  final Random _random;
  final DateTime Function() _clock;
  final double failureRate;
  final Duration accessTokenTtl;

  final Map<String, _MockUser> _users = {};
  final Map<String, _MockLead> _leads = {};
  final Map<String, _MockSession> _refreshTokens = {};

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

    final normalized = path.endsWith('/') && path.length > 1
        ? path.substring(0, path.length - 1)
        : path;

    if (method == 'POST' && normalized == '/auth/token') {
      return _login(_asMap(body));
    }
    if (method == 'POST' && normalized == '/auth/refresh') {
      return _refresh(_asMap(body));
    }
    if (method == 'GET' && normalized == '/leads') {
      return _listLeads(authorization, query ?? const {});
    }
    if (method == 'POST' && normalized == '/leads') {
      return _createLead(authorization, _asMap(body));
    }
    if (method == 'PATCH' && normalized.startsWith('/leads/')) {
      return _updateLead(
        authorization,
        normalized.substring('/leads/'.length),
        _asMap(body),
      );
    }

    return const MockResponse(statusCode: 404, body: {'message': 'Not found'});
  }

  MockResponse _login(Map<String, dynamic> body) {
    final email = body['email'] as String?;
    final password = body['password'] as String?;
    final user = email == null ? null : _users[email];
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
    final session = refreshToken == null ? null : _refreshTokens[refreshToken];
    if (session == null) {
      return const MockResponse(
        statusCode: 401,
        body: {'message': 'Invalid refresh token'},
      );
    }
    _refreshTokens.remove(refreshToken);
    return MockResponse(statusCode: 200, body: _issueTokens(session.user));
  }

  MockResponse _listLeads(String? authorization, Map<String, dynamic> query) {
    final user = _userFromAuth(authorization);
    if (user == null) {
      return const MockResponse(
        statusCode: 401,
        body: {'message': 'Unauthorized'},
      );
    }

    final page = int.tryParse('${query['page'] ?? 1}') ?? 1;
    final search = (query['q'] as String? ?? '').trim().toLowerCase();
    const pageSize = 20;

    final leads = _leads.values.where((lead) {
      if (user.role != 'manager' && lead.assignedTo != user.id) {
        return false;
      }
      if (search.isEmpty) {
        return true;
      }
      return lead.name.toLowerCase().contains(search);
    }).toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final start = (page - 1) * pageSize;
    final slice = start >= leads.length
        ? <_MockLead>[]
        : leads.sublist(start, min(start + pageSize, leads.length));

    return MockResponse(
      statusCode: 200,
      body: {
        'items': slice.map((lead) => lead.toJson()).toList(),
        'page': page,
        'pageSize': pageSize,
        'total': leads.length,
      },
    );
  }

  MockResponse _createLead(String? authorization, Map<String, dynamic> body) {
    final user = _userFromAuth(authorization);
    if (user == null) {
      return const MockResponse(
        statusCode: 401,
        body: {'message': 'Unauthorized'},
      );
    }

    final id = body['id'] as String?;
    if (id == null || id.isEmpty) {
      return const MockResponse(
        statusCode: 400,
        body: {'message': 'Client id is required'},
      );
    }

    final existing = _leads[id];
    if (existing != null) {
      return MockResponse(statusCode: 200, body: existing.toJson());
    }

    final lead = _MockLead(
      id: id,
      name: body['name'] as String? ?? '',
      company: body['company'] as String? ?? '',
      phone: body['phone'] as String? ?? '',
      status: body['status'] as String? ?? 'new',
      assignedTo: user.role == 'manager'
          ? (body['assignedTo'] as String? ?? user.id)
          : user.id,
      version: 1,
      updatedAt: _clock().toUtc(),
    );
    _leads[id] = lead;
    return MockResponse(statusCode: 201, body: lead.toJson());
  }

  MockResponse _updateLead(
    String? authorization,
    String id,
    Map<String, dynamic> body,
  ) {
    final user = _userFromAuth(authorization);
    if (user == null) {
      return const MockResponse(
        statusCode: 401,
        body: {'message': 'Unauthorized'},
      );
    }

    final existing = _leads[id];
    if (existing == null) {
      return const MockResponse(
        statusCode: 404,
        body: {'message': 'Lead not found'},
      );
    }
    if (user.role != 'manager' && existing.assignedTo != user.id) {
      return const MockResponse(
        statusCode: 403,
        body: {'message': 'Forbidden'},
      );
    }

    final nextStatus = body['status'] as String? ?? existing.status;
    if ((nextStatus == 'won' || nextStatus == 'lost') &&
        user.role != 'manager') {
      return const MockResponse(
        statusCode: 403,
        body: {'message': 'Only managers can mark a lead Won or Lost'},
      );
    }

    final version = body['version'] as int?;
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
    _leads[id] = updated;
    return MockResponse(statusCode: 200, body: updated.toJson());
  }

  Map<String, dynamic> _issueTokens(_MockUser user) {
    final now = _clock().toUtc();
    final accessToken = _encodeJwt({
      'sub': user.id,
      'email': user.email,
      'role': user.role,
      'exp': now.add(accessTokenTtl).millisecondsSinceEpoch ~/ 1000,
    });
    final refreshToken = 'refresh-${user.id}-${now.microsecondsSinceEpoch}';
    _refreshTokens[refreshToken] = _MockSession(user);
    return {'accessToken': accessToken, 'refreshToken': refreshToken};
  }

  _MockUser? _userFromAuth(String? authorization) {
    if (authorization == null || !authorization.startsWith('Bearer ')) {
      return null;
    }
    final token = authorization.substring(7);
    final payload = _decodeJwt(token);
    if (payload == null) {
      return null;
    }
    final exp = payload['exp'] as int?;
    if (exp == null || _clock().toUtc().millisecondsSinceEpoch ~/ 1000 >= exp) {
      return null;
    }
    final email = payload['email'] as String?;
    return email == null ? null : _users[email];
  }

  void _seed() {
    _users['rep1@tyrios.test'] = const _MockUser(
      id: 'rep-1',
      email: 'rep1@tyrios.test',
      password: 'Pass@123',
      role: 'rep',
    );
    _users['rep2@tyrios.test'] = const _MockUser(
      id: 'rep-2',
      email: 'rep2@tyrios.test',
      password: 'Pass@123',
      role: 'rep',
    );
    _users['manager@tyrios.test'] = const _MockUser(
      id: 'manager-1',
      email: 'manager@tyrios.test',
      password: 'Pass@123',
      role: 'manager',
    );

    const statuses = ['new', 'contacted', 'qualified', 'won', 'lost'];
    for (var i = 1; i <= 30; i++) {
      final assignedTo = i.isOdd ? 'rep-1' : 'rep-2';
      final id = 'lead-$i';
      _leads[id] = _MockLead(
        id: id,
        name: 'Lead $i',
        company: 'Company $i',
        phone: '9876543${i.toString().padLeft(3, '0')}',
        status: statuses[i % statuses.length],
        assignedTo: assignedTo,
        version: 1,
        updatedAt: DateTime.utc(2026).add(Duration(hours: i)),
      );
    }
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

  String _encodeJwt(Map<String, Object> payload) {
    String encode(Object value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    return '${encode({'alg': 'none', 'typ': 'JWT'})}.${encode(payload)}.mock';
  }

  Map<String, dynamic>? _decodeJwt(String token) {
    final parts = token.split('.');
    if (parts.length != 3) {
      return null;
    }
    try {
      final normalized = base64Url.normalize(parts[1]);
      final decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }
}

class MockResponse {
  const MockResponse({required this.statusCode, required this.body});

  final int statusCode;
  final Map<String, dynamic> body;
}

class _MockUser {
  const _MockUser({
    required this.id,
    required this.email,
    required this.password,
    required this.role,
  });

  final String id;
  final String email;
  final String password;
  final String role;
}

class _MockSession {
  const _MockSession(this.user);

  final _MockUser user;
}

class _MockLead {
  const _MockLead({
    required this.id,
    required this.name,
    required this.company,
    required this.phone,
    required this.status,
    required this.assignedTo,
    required this.version,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String company;
  final String phone;
  final String status;
  final String assignedTo;
  final int version;
  final DateTime updatedAt;

  _MockLead copyWith({
    String? name,
    String? company,
    String? phone,
    String? status,
    int? version,
    DateTime? updatedAt,
  }) {
    return _MockLead(
      id: id,
      name: name ?? this.name,
      company: company ?? this.company,
      phone: phone ?? this.phone,
      status: status ?? this.status,
      assignedTo: assignedTo,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'company': company,
    'phone': phone,
    'status': status,
    'assignedTo': assignedTo,
    'version': version,
    'updatedAt': updatedAt.toIso8601String(),
  };
}
