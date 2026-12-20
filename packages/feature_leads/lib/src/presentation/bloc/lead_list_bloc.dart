import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/lead.dart';
import '../../domain/usecases/watch_leads_usecase.dart';

part 'lead_list_event.dart';
part 'lead_list_state.dart';

class LeadListBloc extends Bloc<LeadListEvent, LeadListState> {
  LeadListBloc({required WatchLeadsUseCase watchLeadsUseCase})
    : _watchLeadsUseCase = watchLeadsUseCase,
      super(const LeadListState.initial()) {
    on<LeadListStarted>(_onStarted);
    on<LeadListUpdated>(_onUpdated);
    on<LeadListFailed>(_onFailed);
  }

  final WatchLeadsUseCase _watchLeadsUseCase;
  StreamSubscription<List<Lead>>? _subscription;

  Future<void> _onStarted(
    LeadListStarted event,
    Emitter<LeadListState> emit,
  ) async {
    emit(const LeadListState.loading());
    await _subscription?.cancel();
    _subscription = _watchLeadsUseCase().listen(
      (leads) => add(LeadListUpdated(leads)),
      onError: (_) => add(const LeadListFailed('Unable to load leads')),
    );
  }

  void _onUpdated(LeadListUpdated event, Emitter<LeadListState> emit) {
    emit(
      event.leads.isEmpty
          ? const LeadListState.empty()
          : LeadListState.success(event.leads),
    );
  }

  void _onFailed(LeadListFailed event, Emitter<LeadListState> emit) {
    emit(LeadListState.failure(event.message));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
