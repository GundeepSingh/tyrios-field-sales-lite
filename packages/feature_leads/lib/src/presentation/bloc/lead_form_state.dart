part of 'lead_form_bloc.dart';

enum LeadFormStatus { initial, loading, ready, saving, success, failure }

class LeadFormState extends Equatable {
  const LeadFormState({
    required this.status,
    this.lead,
    this.originalStatus,
    this.nameError,
    this.companyError,
    this.phoneError,
    this.message,
  });

  const LeadFormState.initial() : this(status: LeadFormStatus.initial);

  const LeadFormState.loading() : this(status: LeadFormStatus.loading);

  const LeadFormState.ready({required Lead lead, LeadStatus? originalStatus})
    : this(
        status: LeadFormStatus.ready,
        lead: lead,
        originalStatus: originalStatus,
      );

  const LeadFormState.success(Lead lead)
    : this(status: LeadFormStatus.success, lead: lead);

  const LeadFormState.failure(String message)
    : this(status: LeadFormStatus.failure, message: message);

  final LeadFormStatus status;
  final Lead? lead;
  final LeadStatus? originalStatus;
  final String? nameError;
  final String? companyError;
  final String? phoneError;
  final String? message;

  LeadFormState copyWith({
    LeadFormStatus? status,
    Lead? lead,
    LeadStatus? originalStatus,
    String? nameError,
    String? companyError,
    String? phoneError,
    String? message,
    bool clearMessage = false,
    bool clearNameError = false,
    bool clearCompanyError = false,
    bool clearPhoneError = false,
  }) {
    return LeadFormState(
      status: status ?? this.status,
      lead: lead ?? this.lead,
      originalStatus: originalStatus ?? this.originalStatus,
      nameError: clearNameError ? null : nameError ?? this.nameError,
      companyError: clearCompanyError
          ? null
          : companyError ?? this.companyError,
      phoneError: clearPhoneError ? null : phoneError ?? this.phoneError,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => [
    status,
    lead,
    originalStatus,
    nameError,
    companyError,
    phoneError,
    message,
  ];
}
