import 'package:dio/dio.dart';

import '../models/lead_model.dart';

class LeadRemoteDataSource {
  const LeadRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<LeadModel>> getLeads({
    required int page,
    String query = '',
    String? accessToken,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/leads',
      queryParameters: {'page': page, 'q': query},
      options: Options(
        headers: {
          if (accessToken != null) 'Authorization': 'Bearer $accessToken',
        },
      ),
    );
    final items = response.data?['items'] as List<dynamic>? ?? const [];
    return items
        .cast<Map<dynamic, dynamic>>()
        .map((item) => LeadModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }
}
