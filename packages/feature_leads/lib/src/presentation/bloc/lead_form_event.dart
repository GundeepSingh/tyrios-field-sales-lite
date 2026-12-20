part of 'lead_form_bloc.dart';

sealed class LeadFormEvent extends Equatable {
  const LeadFormEvent();

  @override
  List<Object?> get props => [];
}

final class LeadFormStarted extends LeadFormEvent {
  const LeadFormStarted();
}

final class LeadFormNameChanged extends LeadFormEvent {
  const LeadFormNameChanged(this.name);

  final String name;

  @override
  List<Object?> get props => [name];
}

final class LeadFormCompanyChanged extends LeadFormEvent {
  const LeadFormCompanyChanged(this.company);

  final String company;

  @override
  List<Object?> get props => [company];
}

final class LeadFormPhoneChanged extends LeadFormEvent {
  const LeadFormPhoneChanged(this.phone);

  final String phone;

  @override
  List<Object?> get props => [phone];
}

final class LeadFormStatusChanged extends LeadFormEvent {
  const LeadFormStatusChanged(this.status);

  final LeadStatus status;

  @override
  List<Object?> get props => [status];
}

final class LeadFormSubmitted extends LeadFormEvent {
  const LeadFormSubmitted();
}
