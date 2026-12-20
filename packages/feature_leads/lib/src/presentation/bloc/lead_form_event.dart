part of 'lead_form_bloc.dart';

sealed class LeadFormEvent extends Equatable {
  const LeadFormEvent();

  @override
  List<Object?> get props => [];
}

final class LeadFormStarted extends LeadFormEvent {
  const LeadFormStarted();
}

final class LeadFormSubmitted extends LeadFormEvent {
  const LeadFormSubmitted({
    required this.name,
    required this.company,
    required this.phone,
    required this.status,
  });

  final String name;
  final String company;
  final String phone;
  final LeadStatus status;

  @override
  List<Object?> get props => [name, company, phone, status];
}
