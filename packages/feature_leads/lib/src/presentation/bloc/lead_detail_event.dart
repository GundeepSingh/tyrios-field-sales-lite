part of 'lead_detail_bloc.dart';

sealed class LeadDetailEvent extends Equatable {
  const LeadDetailEvent();

  @override
  List<Object?> get props => [];
}

final class LeadDetailStarted extends LeadDetailEvent {
  const LeadDetailStarted();
}

final class LeadDetailDeleted extends LeadDetailEvent {
  const LeadDetailDeleted();
}

final class LeadDetailUpdated extends LeadDetailEvent {
  const LeadDetailUpdated(this.lead);

  final Lead? lead;

  @override
  List<Object?> get props => [lead];
}

final class LeadDetailFailed extends LeadDetailEvent {
  const LeadDetailFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
