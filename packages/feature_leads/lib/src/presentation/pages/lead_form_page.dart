import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/lead.dart';
import '../../domain/lead_actor.dart';
import '../bloc/lead_form_bloc.dart';
import '../widgets/lead_status_label.dart';

class LeadFormPage extends StatelessWidget {
  const LeadFormPage({required this.actor, this.leadId, super.key});

  final LeadActor actor;
  final String? leadId;

  bool get _isEditing => leadId != null;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LeadFormBloc, LeadFormState>(
      listener: (context, state) {
        if (state.status == LeadFormStatus.success) {
          Navigator.of(context).pop(state.lead);
        }
      },
      builder: (context, state) {
        final lead = state.lead;
        return Scaffold(
          appBar: AppBar(title: Text(_isEditing ? 'Edit lead' : 'New lead')),
          body: switch (state.status) {
            LeadFormStatus.initial || LeadFormStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            LeadFormStatus.failure => Center(child: Text(state.message ?? '')),
            _ when lead == null => const Center(
              child: CircularProgressIndicator(),
            ),
            _ => _FormBody(
              lead: lead,
              originalStatus: state.originalStatus,
              isManager: actor.isManager,
              isSaving: state.status == LeadFormStatus.saving,
              nameError: state.nameError,
              companyError: state.companyError,
              phoneError: state.phoneError,
              message: state.message,
            ),
          },
        );
      },
    );
  }
}

class _FormBody extends StatelessWidget {
  const _FormBody({
    required this.lead,
    required this.originalStatus,
    required this.isManager,
    required this.isSaving,
    this.nameError,
    this.companyError,
    this.phoneError,
    this.message,
  });

  final Lead lead;
  final LeadStatus? originalStatus;
  final bool isManager;
  final bool isSaving;
  final String? nameError;
  final String? companyError;
  final String? phoneError;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final statuses = leadStatusOptions(
      isManager: isManager,
      current: originalStatus ?? lead.status,
    );
    final selected = statuses.contains(lead.status)
        ? lead.status
        : statuses.first;
    final statusEditable = canEditLeadStatus(
      isManager: isManager,
      current: originalStatus,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextFormField(
          key: const ValueKey('lead-name'),
          initialValue: lead.name,
          decoration: InputDecoration(
            labelText: 'Name',
            errorText: nameError,
            border: const OutlineInputBorder(),
          ),
          textInputAction: TextInputAction.next,
          onChanged: (value) {
            context.read<LeadFormBloc>().add(LeadFormNameChanged(value));
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          key: const ValueKey('lead-company'),
          initialValue: lead.company,
          decoration: InputDecoration(
            labelText: 'Company',
            errorText: companyError,
            border: const OutlineInputBorder(),
          ),
          textInputAction: TextInputAction.next,
          onChanged: (value) {
            context.read<LeadFormBloc>().add(LeadFormCompanyChanged(value));
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          key: const ValueKey('lead-phone'),
          initialValue: lead.phone,
          decoration: InputDecoration(
            labelText: 'Phone',
            errorText: phoneError,
            border: const OutlineInputBorder(),
          ),
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          onChanged: (value) {
            context.read<LeadFormBloc>().add(LeadFormPhoneChanged(value));
          },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<LeadStatus>(
          key: ValueKey(selected),
          initialValue: selected,
          decoration: const InputDecoration(
            labelText: 'Status',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final option in statuses)
              DropdownMenuItem(
                value: option,
                child: Text(leadStatusLabel(option)),
              ),
          ],
          onChanged: isSaving || !statusEditable
              ? null
              : (value) {
                  if (value != null) {
                    context.read<LeadFormBloc>().add(
                      LeadFormStatusChanged(value),
                    );
                  }
                },
        ),
        if (message != null) ...[
          const SizedBox(height: 16),
          Text(
            message!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: isSaving
              ? null
              : () {
                  context.read<LeadFormBloc>().add(const LeadFormSubmitted());
                },
          child: isSaving
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
