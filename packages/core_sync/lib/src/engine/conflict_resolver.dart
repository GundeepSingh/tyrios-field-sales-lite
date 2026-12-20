/// Last-write-wins using updatedAt. Equal timestamps keep the local copy.
class ConflictResolver {
  const ConflictResolver();

  bool serverWins({
    required DateTime localUpdatedAt,
    required DateTime serverUpdatedAt,
  }) {
    return serverUpdatedAt.isAfter(localUpdatedAt);
  }
}
