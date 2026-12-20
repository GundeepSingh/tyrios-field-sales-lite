import 'package:equatable/equatable.dart';

enum LeadStatus { newLead, contacted, qualified, won, lost }

class Lead extends Equatable {
  const Lead({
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
  final LeadStatus status;
  final String assignedTo;
  final int version;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    id,
    name,
    company,
    phone,
    status,
    assignedTo,
    version,
    updatedAt,
  ];
}
