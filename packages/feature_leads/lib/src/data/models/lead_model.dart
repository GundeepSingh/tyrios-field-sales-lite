import '../../domain/entities/lead.dart';

class LeadModel {
  const LeadModel({
    required this.id,
    required this.name,
    required this.company,
    required this.phone,
    required this.status,
    required this.assignedTo,
    required this.version,
    required this.updatedAt,
  });

  factory LeadModel.fromJson(Map<String, dynamic> json) {
    return LeadModel(
      id: json['id'] as String,
      name: json['name'] as String,
      company: json['company'] as String,
      phone: json['phone'] as String,
      status: json['status'] as String,
      assignedTo: json['assignedTo'] as String,
      version: json['version'] as int,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  final String id;
  final String name;
  final String company;
  final String phone;
  final String status;
  final String assignedTo;
  final int version;
  final DateTime updatedAt;

  Lead toEntity() {
    return Lead(
      id: id,
      name: name,
      company: company,
      phone: phone,
      status: _statusFromString(status),
      assignedTo: assignedTo,
      version: version,
      updatedAt: updatedAt,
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

  static LeadStatus _statusFromString(String value) {
    return switch (value) {
      'contacted' => LeadStatus.contacted,
      'qualified' => LeadStatus.qualified,
      'won' => LeadStatus.won,
      'lost' => LeadStatus.lost,
      _ => LeadStatus.newLead,
    };
  }
}
