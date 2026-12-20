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
