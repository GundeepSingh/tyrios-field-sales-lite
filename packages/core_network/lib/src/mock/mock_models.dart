class MockResponse {
  const MockResponse({required this.statusCode, required this.body});

  final int statusCode;
  final Map<String, dynamic> body;
}

class MockUser {
  const MockUser({
    required this.id,
    required this.email,
    required this.password,
    required this.role,
  });

  final String id;
  final String email;
  final String password;
  final String role;

  bool get isManager => role == 'manager';
}

class MockRefreshGrant {
  const MockRefreshGrant({required this.user, required this.expiresAt});

  final MockUser user;
  final DateTime expiresAt;

  bool isExpired(DateTime now) => !now.toUtc().isBefore(expiresAt.toUtc());
}

class MockLead {
  const MockLead({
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

  MockLead copyWith({
    String? name,
    String? company,
    String? phone,
    String? status,
    int? version,
    DateTime? updatedAt,
  }) {
    return MockLead(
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
