import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../domain/lead_actor.dart';
import '../bloc/lead_detail_bloc.dart';
import '../bloc/lead_form_bloc.dart';
import '../widgets/lead_status_label.dart';
import 'lead_form_page.dart';

class LeadDetailPage extends StatelessWidget {
  const LeadDetailPage({required this.actor, required this.leadId, super.key});

  final LeadActor actor;
  final String leadId;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LeadDetailBloc, LeadDetailState>(
      listener: (context, state) {
        if (state.status == LeadDetailStatus.deleted) {
          Navigator.of(context).pop();
        }
        if (state.message != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.message!)));
        }
      },
      builder: (context, state) {
        final lead = state.lead;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Lead'),
            actions: [
              if (lead != null)
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => _openEditor(context),
                  icon: const Icon(Icons.edit),
                ),
              if (lead != null)
                IconButton(
                  tooltip: 'Delete',
                  onPressed: state.isDeleting
                      ? null
                      : () => _confirmDelete(context),
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
          body: switch (state.status) {
            LeadDetailStatus.initial || LeadDetailStatus.loading =>
              const Center(child: CircularProgressIndicator()),
            LeadDetailStatus.missing => const Center(
              child: Text('Lead not found'),
            ),
            LeadDetailStatus.failure => Center(
              child: Text(state.message ?? 'Unable to load lead'),
            ),
            LeadDetailStatus.deleted => const SizedBox.shrink(),
            LeadDetailStatus.success => ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  lead!.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                _DetailRow(label: 'Company', value: lead.company),
                _DetailRow(label: 'Phone', value: lead.phone),
                _DetailRow(
                  label: 'Status',
                  value: leadStatusLabel(lead.status),
                ),
                _DetailRow(label: 'Assigned to', value: lead.assignedTo),
              ],
            ),
          },
        );
      },
    );
  }

  Future<void> _openEditor(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) =>
              GetIt.instance<LeadFormBloc>(param1: actor, param2: leadId)
                ..add(const LeadFormStarted()),
          child: LeadFormPage(actor: actor, leadId: leadId),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete lead?'),
          content: const Text('This removes the lead from this device now.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed == true && context.mounted) {
      context.read<LeadDetailBloc>().add(const LeadDetailDeleted());
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}
