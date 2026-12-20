import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/lead.dart';
import '../../domain/lead_actor.dart';
import '../../domain/lead_validator.dart';
import '../bloc/lead_form_bloc.dart';
import '../widgets/lead_status_label.dart';

class LeadFormPage extends StatefulWidget {
  const LeadFormPage({required this.actor, this.leadId, super.key});

  final LeadActor actor;
  final String? leadId;

  @override
  State<LeadFormPage> createState() => _LeadFormPageState();
}

class _LeadFormPageState extends State<LeadFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _companyController = TextEditingController();
  final _phoneController = TextEditingController();
  final _validator = const LeadValidator();
  LeadStatus _status = LeadStatus.newLead;
  bool _hydrated = false;

  bool get _isEditing => widget.leadId != null;

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LeadFormBloc, LeadFormState>(
      listener: (context, state) {
        if (state.status == LeadFormStatus.ready &&
            state.lead != null &&
            !_hydrated) {
          _hydrated = true;
          _nameController.text = state.lead!.name;
          _companyController.text = state.lead!.company;
          _phoneController.text = state.lead!.phone;
          _status = state.lead!.status;
        }
        if (state.status == LeadFormStatus.success) {
          Navigator.of(context).pop(state.lead);
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: Text(_isEditing ? 'Edit lead' : 'New lead')),
          body: switch (state.status) {
            LeadFormStatus.initial || LeadFormStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            LeadFormStatus.failure => Center(child: Text(state.message ?? '')),
            _ => _FormBody(
              formKey: _formKey,
              nameController: _nameController,
              companyController: _companyController,
              phoneController: _phoneController,
              validator: _validator,
              status: _status,
              isManager: widget.actor.isManager,
              currentStatus: _isEditing ? _status : null,
              isSaving: state.status == LeadFormStatus.saving,
              message: state.message,
              onStatusChanged: (status) => setState(() => _status = status),
              onSubmit: _submit,
            ),
          },
        );
      },
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    context.read<LeadFormBloc>().add(
      LeadFormSubmitted(
        name: _nameController.text,
        company: _companyController.text,
        phone: _phoneController.text,
        status: _status,
      ),
    );
  }
}

class _FormBody extends StatelessWidget {
  const _FormBody({
    required this.formKey,
    required this.nameController,
    required this.companyController,
    required this.phoneController,
    required this.validator,
    required this.status,
    required this.isManager,
    required this.currentStatus,
    required this.isSaving,
    required this.onStatusChanged,
    required this.onSubmit,
    this.message,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController companyController;
  final TextEditingController phoneController;
  final LeadValidator validator;
  final LeadStatus status;
  final bool isManager;
  final LeadStatus? currentStatus;
  final bool isSaving;
  final String? message;
  final ValueChanged<LeadStatus> onStatusChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final statuses = leadStatusOptions(
      isManager: isManager,
      current: currentStatus,
    );
    final selected = statuses.contains(status) ? status : statuses.first;

    return Form(
      key: formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.next,
            validator: validator.validateName,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: companyController,
            decoration: const InputDecoration(
              labelText: 'Company',
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.next,
            validator: validator.validateCompany,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: phoneController,
            decoration: const InputDecoration(
              labelText: 'Phone',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            validator: validator.validatePhone,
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
            onChanged: isSaving
                ? null
                : (value) {
                    if (value != null) {
                      onStatusChanged(value);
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
            onPressed: isSaving ? null : onSubmit,
            child: isSaving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
    );
  }
}
