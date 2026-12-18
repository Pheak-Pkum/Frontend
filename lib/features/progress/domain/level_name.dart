/// A level title such as "Level 4: Nature & Sky (ធម្មជាតិ)" split into the
/// English name and the Khmer word, so cards can style them separately.
class LevelName {
  const LevelName(this.english, this.khmer);

  /// "Nature & Sky". The whole title when it does not follow the usual format.
  final String english;

  /// "ធម្មជាតិ", or null when the title has no part in brackets.
  final String? khmer;

  static final RegExp _levelPrefix = RegExp(
    r'^level\s*\d+\s*[:\-–]\s*',
    caseSensitive: false,
  );
  static final RegExp _bracketSuffix = RegExp(r'^(.*?)\s*\(([^()]+)\)\s*$');

  static LevelName parse(String title) {
    final withoutPrefix = title.trim().replaceFirst(_levelPrefix, '');
    final match = _bracketSuffix.firstMatch(withoutPrefix);
    if (match != null && match.group(1)!.trim().isNotEmpty) {
      return LevelName(match.group(1)!.trim(), match.group(2)!.trim());
    }
    return LevelName(
      withoutPrefix.isEmpty ? title.trim() : withoutPrefix,
      null,
    );
  }
}
