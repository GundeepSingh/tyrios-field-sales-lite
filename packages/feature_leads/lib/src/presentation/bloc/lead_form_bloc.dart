import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/lead.dart';
import '../../domain/lead_actor.dart';
import '../../domain/lead_mutation_exception.dart';
import '../../domain/usecases/create_lead_usecase.dart';
import '../../domain/usecases/get_lead_usecase.dart';
import '../../domain/usecases/update_lead_usecase.dart';

part 'lead_form_event.dart';
part 'lead_form_state.dart';

class LeadFormBloc extends Bloc<LeadFormEvent, LeadFormState> {
  LeadFormBloc({
    required CreateLeadUseCase createLeadUseCase,
    required UpdateLeadUseCase updateLeadUseCase,
    required GetLeadUseCase getLeadUseCase,
    required LeadActor actor,
    this.leadId,
  }) : _createLeadUseCase = createLeadUseCase,
       _updateLeadUseCase = updateLeadUseCase,
       _getLeadUseCase = getLeadUseCase,
       _actor = actor,
       super(const LeadFormState.initial()) {
    on<LeadFormStarted>(_onStarted);
    on<LeadFormSubmitted>(_onSubmitted);
  }

  final CreateLeadUseCase _createLeadUseCase;
  final UpdateLeadUseCase _updateLeadUseCase;
  final GetLeadUseCase _getLeadUseCase;
  final LeadActor _actor;
  final String? leadId;

  Future<void> _onStarted(
    LeadFormStarted event,
    Emitter<LeadFormState> emit,
  ) async {
    if (leadId == null) {
      emit(const LeadFormState.ready());
      return;
    }

    emit(const LeadFormState.loading());
    final lead = await _getLeadUseCase(leadId!);
    if (lead == null) {
      emit(const LeadFormState.failure('Lead not found'));
      return;
    }
    emit(LeadFormState.ready(lead: lead));
  }

  Future<void> _onSubmitted(
    LeadFormSubmitted event,
    Emitter<LeadFormState> emit,
  ) async {
    emit(state.copyWith(status: LeadFormStatus.saving, clearMessage: true));
    try {
      final lead = leadId == null
          ? await _createLeadUseCase(
              CreateLeadParams(
                name: event.name,
                company: event.company,
                phone: event.phone,
                status: event.status,
                assignedTo: _actor.userId,
              ),
            )
          : await _updateLeadUseCase(
              UpdateLeadParams(
                id: leadId!,
                name: event.name,
                company: event.company,
                phone: event.phone,
                status: event.status,
              ),
            );
      emit(LeadFormState.success(lead));
    } on LeadMutationException catch (error) {
      emit(
        state.copyWith(status: LeadFormStatus.ready, message: error.message),
      );
    } on Exception {
      emit(
        state.copyWith(
          status: LeadFormStatus.ready,
          message: 'Unable to save lead',
        ),
      );
    }
  }
}
