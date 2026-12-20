import 'entities/lead.dart';

/// Role rules for lead mutations. UI may hide actions; writes still go through this.
class LeadAccessPolicy {
  const LeadAccessPolicy();

  /// Only managers may change a lead to Won or Lost.
  /// Keeping an existing closed status is allowed so a rep can edit other fields.
  bool canChangeStatus({
    required LeadStatus next,
    required bool isManager,
    LeadStatus? previous,
  }) {
    final closing = next == LeadStatus.won || next == LeadStatus.lost;
    if (!closing || previous == next) {
      return true;
    }
    return isManager;
  }
}
