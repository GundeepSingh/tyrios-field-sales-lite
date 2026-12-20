/// Type-safe Hive model for a cached lead.
class LeadRecord {
  const LeadRecord({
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
}
