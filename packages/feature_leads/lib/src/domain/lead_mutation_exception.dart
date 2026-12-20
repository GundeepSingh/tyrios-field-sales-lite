class LeadMutationException implements Exception {
  const LeadMutationException(this.message);

  final String message;

  @override
  String toString() => message;
}
