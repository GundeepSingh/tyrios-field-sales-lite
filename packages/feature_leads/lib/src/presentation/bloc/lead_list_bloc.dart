import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/lead.dart';
import '../../domain/lead_paging.dart';
import '../../domain/sync/lead_sync_ports.dart';
import '../../domain/usecases/refresh_leads_usecase.dart';
import '../../domain/usecases/watch_leads_usecase.dart';

part 'lead_list_event.dart';
part 'lead_list_state.dart';

class LeadListBloc extends Bloc<LeadListEvent, LeadListState> {
  LeadListBloc({
    required WatchLeadsUseCase watchLeadsUseCase,
    required RefreshLeadsUseCase refreshLeadsUseCase,
    required NetworkStatusMonitor networkStatusMonitor,
    this.searchDebounce = const Duration(milliseconds: 300),
  }) : _watchLeadsUseCase = watchLeadsUseCase,
       _refreshLeadsUseCase = refreshLeadsUseCase,
       _networkStatusMonitor = networkStatusMonitor,
       super(const LeadListState.initial()) {
    on<LeadListStarted>(_onStarted);
    on<LeadListSearchChanged>(_onSearchChanged);
    on<_LeadListSearchApplied>(_onSearchApplied);
    on<LeadListRefreshed>(_onRefreshed);
    on<LeadListNextPageRequested>(_onNextPageRequested);
    on<LeadListRetried>(_onRetried);
    on<LeadListCacheUpdated>(_onCacheUpdated);
    on<LeadListFailed>(_onFailed);
    on<LeadListConnectivityChanged>(_onConnectivityChanged);
  }

  final WatchLeadsUseCase _watchLeadsUseCase;
  final RefreshLeadsUseCase _refreshLeadsUseCase;
  final NetworkStatusMonitor _networkStatusMonitor;
  final Duration searchDebounce;

  StreamSubscription<List<Lead>>? _cacheSubscription;
  StreamSubscription<bool>? _connectivitySubscription;
  Timer? _searchDebounce;
  List<Lead> _cachedLeads = const [];
  bool _receivedCache = false;
  bool _syncCompleted = false;
  bool _lastSyncFailed = false;

  Future<void> _onStarted(
    LeadListStarted event,
    Emitter<LeadListState> emit,
  ) async {
    emit(
      state.copyWith(
        status: LeadListStatus.loading,
        query: '',
        page: 1,
        clearMessage: true,
      ),
    );
    await _listenToConnectivity();
    await _subscribeToCache('');
    await _refresh(emit, showLoaderWhenEmpty: true);
  }

  void _onSearchChanged(
    LeadListSearchChanged event,
    Emitter<LeadListState> emit,
  ) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(searchDebounce, () {
      add(_LeadListSearchApplied(event.query));
    });
  }

  Future<void> _onSearchApplied(
    _LeadListSearchApplied event,
    Emitter<LeadListState> emit,
  ) async {
    emit(state.copyWith(query: event.query, page: 1, clearMessage: true));
    await _subscribeToCache(event.query);
  }

  Future<void> _onRefreshed(
    LeadListRefreshed event,
    Emitter<LeadListState> emit,
  ) {
    return _refresh(emit, showLoaderWhenEmpty: false);
  }

  void _onNextPageRequested(
    LeadListNextPageRequested event,
    Emitter<LeadListState> emit,
  ) {
    if (!state.hasMore || state.status != LeadListStatus.success) {
      return;
    }
    emit(_visibleState(page: state.page + 1));
  }

  Future<void> _onRetried(
    LeadListRetried event,
    Emitter<LeadListState> emit,
  ) async {
    emit(state.copyWith(status: LeadListStatus.loading, clearMessage: true));
    await _refresh(emit, showLoaderWhenEmpty: true);
  }

  void _onCacheUpdated(
    LeadListCacheUpdated event,
    Emitter<LeadListState> emit,
  ) {
    _cachedLeads = event.leads;
    _receivedCache = true;
    emit(_visibleState());
  }

  void _onFailed(LeadListFailed event, Emitter<LeadListState> emit) {
    emit(
      state.copyWith(
        status: LeadListStatus.failure,
        message: event.message,
        isRefreshing: false,
      ),
    );
  }

  void _onConnectivityChanged(
    LeadListConnectivityChanged event,
    Emitter<LeadListState> emit,
  ) {
    emit(state.copyWith(isOffline: !event.isOnline));
  }

  Future<void> _refresh(
    Emitter<LeadListState> emit, {
    required bool showLoaderWhenEmpty,
  }) async {
    emit(
      state.copyWith(
        isRefreshing: true,
        status: showLoaderWhenEmpty && _cachedLeads.isEmpty
            ? LeadListStatus.loading
            : state.status,
      ),
    );

    final succeeded = await _refreshLeadsUseCase();
    _syncCompleted = true;
    _lastSyncFailed = !succeeded;
    emit(state.copyWith(isRefreshing: false));
    emit(_visibleState());
  }

  Future<void> _subscribeToCache(String query) async {
    await _cacheSubscription?.cancel();
    _receivedCache = false;
    _cacheSubscription = _watchLeadsUseCase(query: query).listen(
      (leads) => add(LeadListCacheUpdated(leads)),
      onError: (_) => add(const LeadListFailed('Unable to load leads')),
    );
  }

  Future<void> _listenToConnectivity() async {
    final online = await _networkStatusMonitor.isOnline;
    add(LeadListConnectivityChanged(online));
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = _networkStatusMonitor.onStatusChanged.listen(
      (online) => add(LeadListConnectivityChanged(online)),
    );
  }

  LeadListState _visibleState({int? page}) {
    final currentPage = page ?? state.page;
    final visibleCount = currentPage * LeadPaging.pageSize;
    final visible = _cachedLeads.take(visibleCount).toList(growable: false);
    final hasMore = _cachedLeads.length > visible.length;

    if (!_receivedCache && visible.isEmpty) {
      return state.copyWith(
        status: LeadListStatus.loading,
        leads: const [],
        page: currentPage,
        hasMore: false,
      );
    }

    if (visible.isEmpty) {
      if (!_syncCompleted && !_lastSyncFailed) {
        return state.copyWith(
          status: LeadListStatus.loading,
          leads: const [],
          page: 1,
          hasMore: false,
        );
      }
      if (_lastSyncFailed) {
        return state.copyWith(
          status: LeadListStatus.failure,
          leads: const [],
          page: 1,
          hasMore: false,
          message: state.isOffline
              ? 'No cached leads available offline'
              : 'Unable to load leads',
        );
      }
      return state.copyWith(
        status: LeadListStatus.empty,
        leads: const [],
        page: 1,
        hasMore: false,
        clearMessage: true,
      );
    }

    return state.copyWith(
      status: LeadListStatus.success,
      leads: visible,
      page: currentPage,
      hasMore: hasMore,
      clearMessage: true,
    );
  }

  @override
  Future<void> close() async {
    _searchDebounce?.cancel();
    await _cacheSubscription?.cancel();
    await _connectivitySubscription?.cancel();
    return super.close();
  }
}
