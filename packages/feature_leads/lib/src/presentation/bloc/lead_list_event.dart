part of 'lead_list_bloc.dart';

sealed class LeadListEvent extends Equatable {
  const LeadListEvent();

  @override
  List<Object?> get props => [];
}

final class LeadListStarted extends LeadListEvent {
  const LeadListStarted();
}
