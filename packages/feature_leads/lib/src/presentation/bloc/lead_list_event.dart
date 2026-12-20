part of 'lead_list_bloc.dart';

sealed class LeadListEvent extends Equatable {
  const LeadListEvent();

  @override
  List<Object?> get props => [];
}

final class LeadListStarted extends LeadListEvent {
  const LeadListStarted();
}

final class LeadListSearchChanged extends LeadListEvent {
  const LeadListSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class LeadListRefreshed extends LeadListEvent {
  const LeadListRefreshed();
}

final class LeadListNextPageRequested extends LeadListEvent {
  const LeadListNextPageRequested();
}

final class LeadListRetried extends LeadListEvent {
  const LeadListRetried();
}

final class LeadListCacheUpdated extends LeadListEvent {
  const LeadListCacheUpdated(this.leads);

  final List<Lead> leads;

  @override
  List<Object?> get props => [leads];
}

final class LeadListFailed extends LeadListEvent {
  const LeadListFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

final class LeadListConnectivityChanged extends LeadListEvent {
  const LeadListConnectivityChanged(this.isOnline);

  final bool isOnline;

  @override
  List<Object?> get props => [isOnline];
}

final class _LeadListSearchApplied extends LeadListEvent {
  const _LeadListSearchApplied(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}
