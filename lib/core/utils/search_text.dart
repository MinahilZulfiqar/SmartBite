/// True when every word of [query] is somewhere in [text]. Big and small
/// letters are the same, and an empty query matches everything.
bool matchesSearch(String query, String text) {
  final lowerText = text.toLowerCase();
  final words = query.toLowerCase().split(RegExp(r'\s+'));
  return words.every((word) {
    if (lowerText.contains(word)) return true;
    // "burgers" also finds "burger". The word must end there, or "fries"
    // would find "fried".
    if (word.length < 4 || !word.endsWith('s')) return false;
    final single = RegExp.escape(word.substring(0, word.length - 1));
    return lowerText.contains(RegExp('$single(?![a-z])'));
  });
}
