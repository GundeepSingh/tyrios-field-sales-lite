import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';

import '../models/lead_model.dart';

class LeadConflictException implements Exception {
  const LeadConflictException(this.serverLead);

  final LeadModel serverLead;
}

class LeadRemoteDataSource {
  const LeadRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<LeadModel>> getLeads({
    required int page,
    String query = '',
  }) async {
    final pageResult = await getLeadsPage(page: page, query: query);
    return pageResult.items;
  }

  Future<({List<LeadModel> items, int total})> getLeadsPage({
    required int page,
    String query = '',
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/leads',
      queryParameters: {'page': page, 'q': query},
    );
    final items = response.data?['items'] as List<dynamic>? ?? const [];
    final total = response.data?['total'] as int? ?? items.length;
    return (
      items: items
          .cast<Map<dynamic, dynamic>>()
          .map((item) => LeadModel.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      total: total,
    );
  }

  Future<List<LeadModel>> getAllLeads() async {
    final leads = <LeadModel>[];
    var page = 1;
    while (true) {
      final result = await getLeadsPage(page: page);
      leads.addAll(result.items);
      if (leads.length >= result.total || result.items.isEmpty) {
        return leads;
      }
      page += 1;
    }
  }

  Future<LeadModel> createLead(Map<String, dynamic> payload) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/leads',
      data: payload,
    );
    return LeadModel.fromJson(response.data ?? const {});
  }

  Future<LeadModel> updateLead(Map<String, dynamic> payload) async {
    final id = payload['id'] as String;
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/leads/$id',
        data: payload,
      );
      return LeadModel.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      final conflict = _conflictLead(error);
      if (conflict != null) {
        throw LeadConflictException(conflict);
      }
      rethrow;
    }
  }

  Future<void> deleteLead(String id) {
    return _dio.delete<void>('/leads/$id');
  }

  LeadModel? _conflictLead(DioException error) {
    final apiError = error.error;
    final isConflict =
        error.response?.statusCode == 409 || apiError is ConflictException;
    if (!isConflict) {
      return null;
    }

    final data = error.response?.data;
    if (data is Map && data['lead'] is Map) {
      return LeadModel.fromJson(Map<String, dynamic>.from(data['lead'] as Map));
    }
    return null;
  }
}
