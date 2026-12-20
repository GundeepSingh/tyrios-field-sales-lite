part of 'lead_list_bloc.dart';

enum LeadListStatus { initial, loading, success, empty, failure }

class LeadListState extends Equatable {
  const LeadListState({
    required this.status,
    this.leads = const [],
    this.query = '',
    this.page = 1,
    this.hasMore = false,
    this.isRefreshing = false,
    this.isOffline = false,
    this.message,
  });

  const LeadListState.initial() : this(status: LeadListStatus.initial);

  final LeadListStatus status;
  final List<Lead> leads;
  final String query;
  final int page;
  final bool hasMore;
  final bool isRefreshing;
  final bool isOffline;
  final String? message;

  LeadListState copyWith({
    LeadListStatus? status,
    List<Lead>? leads,
    String? query,
    int? page,
    bool? hasMore,
    bool? isRefreshing,
    bool? isOffline,
    String? message,
    bool clearMessage = false,
  }) {
    return LeadListState(
      status: status ?? this.status,
      leads: leads ?? this.leads,
      query: query ?? this.query,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isOffline: isOffline ?? this.isOffline,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => [
    status,
    leads,
    query,
    page,
    hasMore,
    isRefreshing,
    isOffline,
    message,
  ];
}
