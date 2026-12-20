import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/lead.dart';
import '../../domain/usecases/get_leads_usecase.dart';

part 'lead_list_event.dart';
part 'lead_list_state.dart';

class LeadListBloc extends Bloc<LeadListEvent, LeadListState> {
  LeadListBloc({required GetLeadsUseCase getLeadsUseCase})
    : _getLeadsUseCase = getLeadsUseCase,
      super(const LeadListState.initial()) {
    on<LeadListStarted>(_onStarted);
  }

  final GetLeadsUseCase _getLeadsUseCase;

  Future<void> _onStarted(
    LeadListStarted event,
    Emitter<LeadListState> emit,
  ) async {
    emit(const LeadListState.loading());
    try {
      final page = await _getLeadsUseCase(const GetLeadsParams(page: 1));
      emit(
        page.items.isEmpty
            ? const LeadListState.empty()
            : LeadListState.success(page.items),
      );
    } on Exception {
      emit(const LeadListState.failure('Unable to load leads'));
    }
  }
}
