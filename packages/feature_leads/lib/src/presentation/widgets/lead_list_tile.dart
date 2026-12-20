import 'package:flutter/material.dart';

import '../../domain/entities/lead.dart';
import 'lead_status_label.dart';

class LeadListTile extends StatelessWidget {
  const LeadListTile({required this.lead, required this.onTap, super.key});

  final Lead lead;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      title: Text(lead.name),
      subtitle: Text('${lead.company} · ${lead.phone}'),
      trailing: Chip(label: Text(leadStatusLabel(lead.status))),
    );
  }
}
