import 'package:core_storage/core_storage.dart';

import '../models/lead_model.dart';

class LeadLocalDataSource {
  const LeadLocalDataSource(this._leadCacheRepository);

  final LeadCacheRepository _leadCacheRepository;

  Future<LeadModel?> readById(String id) async {
    final record = await _leadCacheRepository.getById(id);
    return record == null ? null : _toModel(record);
  }

  Future<List<LeadModel>> readLeads() async {
    final records = await _leadCacheRepository.getAll();
    return records.map(_toModel).toList(growable: false);
  }

  Stream<List<LeadModel>> watchLeads() {
    return _leadCacheRepository.watchAll().map(
      (records) => records.map(_toModel).toList(growable: false),
    );
  }

  Future<void> upsert(LeadModel lead) {
    return _leadCacheRepository.upsert(_toRecord(lead));
  }

  Future<void> delete(String id) => _leadCacheRepository.delete(id);

  LeadRecord _toRecord(LeadModel model) {
    return LeadRecord(
      id: model.id,
      name: model.name,
      company: model.company,
      phone: model.phone,
      status: model.status,
      assignedTo: model.assignedTo,
      version: model.version,
      updatedAt: model.updatedAt,
    );
  }

  LeadModel _toModel(LeadRecord record) {
    return LeadModel(
      id: record.id,
      name: record.name,
      company: record.company,
      phone: record.phone,
      status: record.status,
      assignedTo: record.assignedTo,
      version: record.version,
      updatedAt: record.updatedAt,
    );
  }
}
