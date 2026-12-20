import '../entities/lead.dart';

class LeadPage {
  const LeadPage({
    required this.items,
    required this.page,
    required this.total,
  });

  final List<Lead> items;
  final int page;
  final int total;
}

/// Local-first lead store. Reads and writes go to Hive only.
abstract class LeadRepository {
  Future<LeadPage> getLeads({required int page, String query = ''});

  Stream<List<Lead>> watchLeads({String query = ''});

  Future<Lead?> getById(String id);

  Future<void> saveLocal(Lead lead);

  Future<void> deleteLocal(String id);
}
