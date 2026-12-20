import 'package:core_common/core_common.dart';

import '../../domain/repositories/lead_repository.dart';
import '../datasources/lead_local_datasource.dart';
import '../datasources/lead_remote_datasource.dart';

class LeadRepositoryImpl implements LeadRepository {
  const LeadRepositoryImpl({
    required LeadRemoteDataSource remoteDataSource,
    required LeadLocalDataSource localDataSource,
    required TokenStore tokenStore,
  }) : _remoteDataSource = remoteDataSource,
       _localDataSource = localDataSource,
       _tokenStore = tokenStore;

  final LeadRemoteDataSource _remoteDataSource;
  final LeadLocalDataSource _localDataSource;
  final TokenStore _tokenStore;

  @override
  Future<LeadPage> getLeads({required int page, String query = ''}) async {
    try {
      final token = await _tokenStore.readAccessToken();
      final remote = await _remoteDataSource.getLeads(
        page: page,
        query: query,
        accessToken: token,
      );
      if (page == 1 && query.isEmpty) {
        await _localDataSource.cacheLeads(remote);
      }
      return LeadPage(
        items: remote.map((model) => model.toEntity()).toList(),
        page: page,
        total: remote.length,
      );
    } on Exception {
      final cached = _localDataSource.readLeads();
      if (cached.isEmpty) {
        rethrow;
      }
      return LeadPage(
        items: cached.map((model) => model.toEntity()).toList(),
        page: 1,
        total: cached.length,
      );
    }
  }
}
