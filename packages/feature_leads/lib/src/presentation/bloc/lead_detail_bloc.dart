import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/lead.dart';
import '../../domain/lead_mutation_exception.dart';
import '../../domain/usecases/delete_lead_usecase.dart';
import '../../domain/usecases/watch_lead_usecase.dart';

part 'lead_detail_event.dart';
part 'lead_detail_state.dart';

class LeadDetailBloc extends Bloc<LeadDetailEvent, LeadDetailState> {
  LeadDetailBloc({
    required WatchLeadUseCase watchLeadUseCase,
    required DeleteLeadUseCase deleteLeadUseCase,
    required this.leadId,
  }) : _watchLeadUseCase = watchLeadUseCase,
       _deleteLeadUseCase = deleteLeadUseCase,
       super(const LeadDetailState.initial()) {
    on<LeadDetailStarted>(_onStarted);
    on<LeadDetailDeleted>(_onDeleted);
    on<LeadDetailUpdated>(_onUpdated);
    on<LeadDetailFailed>(_onFailed);
  }

  final WatchLeadUseCase _watchLeadUseCase;
  final DeleteLeadUseCase _deleteLeadUseCase;
  final String leadId;
  StreamSubscription<Lead?>? _subscription;

  Future<void> _onStarted(
    LeadDetailStarted event,
    Emitter<LeadDetailState> emit,
  ) async {
    emit(const LeadDetailState.loading());
    await _subscription?.cancel();
    _subscription = _watchLeadUseCase(leadId).listen(
      (lead) => add(LeadDetailUpdated(lead)),
      onError: (_) => add(const LeadDetailFailed('Unable to load lead')),
    );
  }

  Future<void> _onDeleted(
    LeadDetailDeleted event,
    Emitter<LeadDetailState> emit,
  ) async {
    emit(state.copyWith(isDeleting: true, clearMessage: true));
    try {
      await _deleteLeadUseCase(leadId);
      emit(const LeadDetailState.deleted());
    } on LeadMutationException catch (error) {
      emit(state.copyWith(isDeleting: false, message: error.message));
    } on Exception {
      emit(state.copyWith(isDeleting: false, message: 'Unable to delete lead'));
    }
  }

  void _onUpdated(LeadDetailUpdated event, Emitter<LeadDetailState> emit) {
    if (state.status == LeadDetailStatus.deleted) {
      return;
    }
    if (event.lead == null) {
      emit(const LeadDetailState.missing());
      return;
    }
    emit(LeadDetailState.success(event.lead!));
  }

  void _onFailed(LeadDetailFailed event, Emitter<LeadDetailState> emit) {
    emit(LeadDetailState.failure(event.message));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
