/// First unassigned run of rows. Inputs are zero-based half-open ranges;
/// the result uses inclusive row numbers as displayed in the UI.
(int, int)? firstFreeRange(int rowCount, Iterable<(int, int)> assigned,
    Set<int> completed, Set<int> reserved) {
  final ranges = assigned.toList()
    ..sort((a, b) => a.$1.compareTo(b.$1));
  var start = 0;
  for (final range in [...ranges, (rowCount, rowCount)]) {
    while (start < range.$1 && (completed.contains(start) || reserved.contains(start))) {
      start++;
    }
    if (start < range.$1) {
      if (completed.isEmpty && reserved.isEmpty) return (start + 1, range.$1);
      var end = start + 1;
      while (end < range.$1 && !completed.contains(end) && !reserved.contains(end)) {
        end++;
      }
      return (start + 1, end);
    }
    if (range.$2 > start) start = range.$2;
  }
  return null;
}
