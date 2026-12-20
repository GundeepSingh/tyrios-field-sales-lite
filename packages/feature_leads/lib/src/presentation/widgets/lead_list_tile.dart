import 'package:flutter/material.dart';

import '../../domain/entities/lead.dart';

class LeadListTile extends StatelessWidget {
  const LeadListTile({required this.lead, super.key});

  final Lead lead;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(lead.name),
      subtitle: Text('${lead.company} · ${lead.phone}'),
      trailing: Chip(label: Text(_statusLabel(lead.status))),
    );
  }

  String _statusLabel(LeadStatus status) {
    return switch (status) {
      LeadStatus.newLead => 'New',
      LeadStatus.contacted => 'Contacted',
      LeadStatus.qualified => 'Qualified',
      LeadStatus.won => 'Won',
      LeadStatus.lost => 'Lost',
    };
  }
}
