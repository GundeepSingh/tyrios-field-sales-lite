import '../models/lead_record.dart';

abstract class LeadCacheRepository {
  Future<LeadRecord?> getById(String id);

  Future<List<LeadRecord>> getAll();

  Future<void> replaceAll(List<LeadRecord> leads);

  Future<void> upsert(LeadRecord lead);

  Future<void> delete(String id);

  Future<void> clear();

  Stream<List<LeadRecord>> watchAll();
}
