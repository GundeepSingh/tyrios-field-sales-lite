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

abstract class LeadRepository {
  Future<LeadPage> getLeads({required int page, String query = ''});
}
