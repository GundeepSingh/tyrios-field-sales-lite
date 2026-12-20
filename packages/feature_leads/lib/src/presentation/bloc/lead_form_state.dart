part of 'lead_form_bloc.dart';

enum LeadFormStatus { initial, loading, ready, saving, success, failure }

class LeadFormState extends Equatable {
  const LeadFormState({required this.status, this.lead, this.message});

  const LeadFormState.initial() : this(status: LeadFormStatus.initial);

  const LeadFormState.loading() : this(status: LeadFormStatus.loading);

  const LeadFormState.ready({Lead? lead})
    : this(status: LeadFormStatus.ready, lead: lead);

  const LeadFormState.success(Lead lead)
    : this(status: LeadFormStatus.success, lead: lead);

  const LeadFormState.failure(String message)
    : this(status: LeadFormStatus.failure, message: message);

  final LeadFormStatus status;
  final Lead? lead;
  final String? message;

  LeadFormState copyWith({
    LeadFormStatus? status,
    Lead? lead,
    String? message,
    bool clearMessage = false,
  }) {
    return LeadFormState(
      status: status ?? this.status,
      lead: lead ?? this.lead,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => [status, lead, message];
}
