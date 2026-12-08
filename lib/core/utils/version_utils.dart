/// Semantic-version comparison used by the startup version gate.
///
/// Compares up to three dot-separated numeric parts. Build and pre-release
/// suffixes (`1.0.0+4`, `1.2.0-beta`) are ignored, and missing parts are
/// treated as zero (`1.2` == `1.2.0`).
bool isVersionBelow(String current, String minimum) {
  final currentParts = _numericParts(current);
  final minimumParts = _numericParts(minimum);

  for (var i = 0; i < 3; i++) {
    if (currentParts[i] == minimumParts[i]) continue;
    return currentParts[i] < minimumParts[i];
  }
  return false;
}

List<int> _numericParts(String version) {
  final core = version.split('+').first.split('-').first;
  final parts =
      core.split('.').map((part) => int.tryParse(part.trim()) ?? 0).toList();
  while (parts.length < 3) {
    parts.add(0);
  }
  return parts;
}
