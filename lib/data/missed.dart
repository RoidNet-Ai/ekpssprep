/// Tracks which questions the user last answered wrong, so they can
/// review them. Pure list logic, persisted as a string list by callers.
List<String> updateMissed(List<String> current, String id, bool correct) {
  final next = [...current]..remove(id);
  if (!correct) next.add(id);
  return next;
}
