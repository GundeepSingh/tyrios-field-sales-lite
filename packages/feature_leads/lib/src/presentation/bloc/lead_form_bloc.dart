import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/lead.dart';
import '../../domain/lead_actor.dart';
import '../../domain/lead_mutation_exception.dart';
import '../../domain/lead_validator.dart';
import '../../domain/usecases/create_lead_usecase.dart';
import '../../domain/usecases/get_lead_usecase.dart';
import '../../domain/usecases/update_lead_usecase.dart';
import '../widgets/lead_status_label.dart';

part 'lead_form_event.dart';
part 'lead_form_state.dart';

class LeadFormBloc extends Bloc<LeadFormEvent, LeadFormState> {
  LeadFormBloc({
    required CreateLeadUseCase createLeadUseCase,
    required UpdateLeadUseCase updateLeadUseCase,
    required GetLeadUseCase getLeadUseCase,
    required LeadActor actor,
    this.leadId,
    LeadValidator validator = const LeadValidator(),
    DateTime Function()? clock,
  }) : _createLeadUseCase = createLeadUseCase,
       _updateLeadUseCase = updateLeadUseCase,
       _getLeadUseCase = getLeadUseCase,
       _actor = actor,
       _validator = validator,
       _clock = clock ?? DateTime.now,
       super(
         leadId == null
             ? LeadFormState.ready(
                 lead: Lead(
                   id: '',
                   name: '',
                   company: '',
                   phone: '',
                   status: LeadStatus.newLead,
                   assignedTo: actor.userId,
                   version: 1,
                   updatedAt: (clock ?? DateTime.now)().toUtc(),
                 ),
               )
             : const LeadFormState.initial(),
       ) {
    on<LeadFormStarted>(_onStarted);
    on<LeadFormNameChanged>(_onNameChanged);
    on<LeadFormCompanyChanged>(_onCompanyChanged);
    on<LeadFormPhoneChanged>(_onPhoneChanged);
    on<LeadFormStatusChanged>(_onStatusChanged);
    on<LeadFormSubmitted>(_onSubmitted);
  }

  final CreateLeadUseCase _createLeadUseCase;
  final UpdateLeadUseCase _updateLeadUseCase;
  final GetLeadUseCase _getLeadUseCase;
  final LeadActor _actor;
  final LeadValidator _validator;
  final DateTime Function() _clock;
  final String? leadId;

  Future<void> _onStarted(
    LeadFormStarted event,
    Emitter<LeadFormState> emit,
  ) async {
    if (leadId == null) {
      emit(LeadFormState.ready(lead: state.lead ?? _emptyLead()));
      return;
    }

    emit(const LeadFormState.loading());
    final lead = await _getLeadUseCase(leadId!);
    if (lead == null) {
      emit(const LeadFormState.failure('Lead not found'));
      return;
    }
    emit(LeadFormState.ready(lead: lead, originalStatus: lead.status));
  }

  void _onNameChanged(LeadFormNameChanged event, Emitter<LeadFormState> emit) {
    final lead = state.lead;
    if (lead == null) {
      return;
    }
    emit(
      state.copyWith(
        lead: lead.copyWith(name: event.name),
        clearNameError: true,
        clearMessage: true,
      ),
    );
  }

  void _onCompanyChanged(
    LeadFormCompanyChanged event,
    Emitter<LeadFormState> emit,
  ) {
    final lead = state.lead;
    if (lead == null) {
      return;
    }
    emit(
      state.copyWith(
        lead: lead.copyWith(company: event.company),
        clearCompanyError: true,
        clearMessage: true,
      ),
    );
  }

  void _onPhoneChanged(
    LeadFormPhoneChanged event,
    Emitter<LeadFormState> emit,
  ) {
    final lead = state.lead;
    if (lead == null) {
      return;
    }
    emit(
      state.copyWith(
        lead: lead.copyWith(phone: event.phone),
        clearPhoneError: true,
        clearMessage: true,
      ),
    );
  }

  void _onStatusChanged(
    LeadFormStatusChanged event,
    Emitter<LeadFormState> emit,
  ) {
    final lead = state.lead;
    if (lead == null) {
      return;
    }
    if (!canEditLeadStatus(
      isManager: _actor.isManager,
      current: state.originalStatus,
    )) {
      return;
    }
    emit(
      state.copyWith(
        lead: lead.copyWith(status: event.status),
        clearMessage: true,
      ),
    );
  }

  Future<void> _onSubmitted(
    LeadFormSubmitted event,
    Emitter<LeadFormState> emit,
  ) async {
    final lead = state.lead;
    if (lead == null) {
      return;
    }

    final nameError = _validator.validateName(lead.name);
    final companyError = _validator.validateCompany(lead.company);
    final phoneError = _validator.validatePhone(lead.phone);
    if (nameError != null || companyError != null || phoneError != null) {
      emit(
        LeadFormState(
          status: LeadFormStatus.ready,
          lead: lead,
          originalStatus: state.originalStatus,
          nameError: nameError,
          companyError: companyError,
          phoneError: phoneError,
        ),
      );
      return;
    }

    emit(state.copyWith(status: LeadFormStatus.saving, clearMessage: true));
    try {
      final saved = leadId == null
          ? await _createLeadUseCase(
              CreateLeadParams(
                name: lead.name,
                company: lead.company,
                phone: lead.phone,
                status: lead.status,
                assignedTo: _actor.userId,
              ),
            )
          : await _updateLeadUseCase(
              UpdateLeadParams(
                id: leadId!,
                name: lead.name,
                company: lead.company,
                phone: lead.phone,
                status: lead.status,
              ),
            );
      emit(LeadFormState.success(saved));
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

  Lead _emptyLead() {
    return Lead(
      id: '',
      name: '',
      company: '',
      phone: '',
      status: LeadStatus.newLead,
      assignedTo: _actor.userId,
      version: 1,
      updatedAt: _clock().toUtc(),
    );
  }
}
