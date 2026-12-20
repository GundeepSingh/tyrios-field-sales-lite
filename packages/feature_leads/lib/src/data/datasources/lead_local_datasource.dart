import 'package:core_storage/core_storage.dart';

import '../models/lead_model.dart';

class LeadLocalDataSource {
  const LeadLocalDataSource(this._hiveStorage);

  final HiveStorage _hiveStorage;

  Future<void> cacheLeads(List<LeadModel> leads) async {
    final box = _hiveStorage.leadsBox;
    await box.clear();
    for (final lead in leads) {
      await box.put(lead.id, lead.toJson());
    }
  }

  List<LeadModel> readLeads() {
    return _hiveStorage.leadsBox.values
        .whereType<Map<dynamic, dynamic>>()
        .map((item) => LeadModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }
}
