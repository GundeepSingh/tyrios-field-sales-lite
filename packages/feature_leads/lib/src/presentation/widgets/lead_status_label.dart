import '../../domain/entities/lead.dart';

String leadStatusLabel(LeadStatus status) {
  return switch (status) {
    LeadStatus.newLead => 'New',
    LeadStatus.contacted => 'Contacted',
    LeadStatus.qualified => 'Qualified',
    LeadStatus.won => 'Won',
    LeadStatus.lost => 'Lost',
  };
}

List<LeadStatus> leadStatusOptions({
  required bool isManager,
  LeadStatus? current,
}) {
  return [
    LeadStatus.newLead,
    LeadStatus.contacted,
    LeadStatus.qualified,
    if (isManager || current == LeadStatus.won) LeadStatus.won,
    if (isManager || current == LeadStatus.lost) LeadStatus.lost,
  ];
}

/// Reps can edit status until a lead is already Won or Lost.
bool canEditLeadStatus({required bool isManager, LeadStatus? current}) {
  if (isManager || current == null) {
    return true;
  }
  return current != LeadStatus.won && current != LeadStatus.lost;
}
