part of 'lead_detail_bloc.dart';

enum LeadDetailStatus { initial, loading, success, missing, deleted, failure }

class LeadDetailState extends Equatable {
  const LeadDetailState({
    required this.status,
    this.lead,
    this.isDeleting = false,
    this.message,
  });

  const LeadDetailState.initial() : this(status: LeadDetailStatus.initial);

  const LeadDetailState.loading() : this(status: LeadDetailStatus.loading);

  const LeadDetailState.success(Lead lead)
    : this(status: LeadDetailStatus.success, lead: lead);

  const LeadDetailState.missing() : this(status: LeadDetailStatus.missing);

  const LeadDetailState.deleted() : this(status: LeadDetailStatus.deleted);

  const LeadDetailState.failure(String message)
    : this(status: LeadDetailStatus.failure, message: message);

  final LeadDetailStatus status;
  final Lead? lead;
  final bool isDeleting;
  final String? message;

  LeadDetailState copyWith({
    LeadDetailStatus? status,
    Lead? lead,
    bool? isDeleting,
    String? message,
    bool clearMessage = false,
  }) {
    return LeadDetailState(
      status: status ?? this.status,
      lead: lead ?? this.lead,
      isDeleting: isDeleting ?? this.isDeleting,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => [status, lead, isDeleting, message];
}
