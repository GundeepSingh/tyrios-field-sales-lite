part of 'lead_list_bloc.dart';

enum LeadListStatus { initial, loading, success, empty, failure }

class LeadListState extends Equatable {
  const LeadListState._({
    required this.status,
    this.leads = const [],
    this.message,
  });

  const LeadListState.initial() : this._(status: LeadListStatus.initial);

  const LeadListState.loading() : this._(status: LeadListStatus.loading);

  const LeadListState.success(List<Lead> leads)
    : this._(status: LeadListStatus.success, leads: leads);

  const LeadListState.empty() : this._(status: LeadListStatus.empty);

  const LeadListState.failure(String message)
    : this._(status: LeadListStatus.failure, message: message);

  final LeadListStatus status;
  final List<Lead> leads;
  final String? message;

  @override
  List<Object?> get props => [status, leads, message];
}
