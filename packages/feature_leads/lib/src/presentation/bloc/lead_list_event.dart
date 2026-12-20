part of 'lead_list_bloc.dart';

sealed class LeadListEvent extends Equatable {
  const LeadListEvent();

  @override
  List<Object?> get props => [];
}

final class LeadListStarted extends LeadListEvent {
  const LeadListStarted();
}

final class LeadListUpdated extends LeadListEvent {
  const LeadListUpdated(this.leads);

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
