// The search rules. Explore, the menu page and the admin lists all use them.

/// Words that say nothing about the food, such as in "restaurants in Gulberg".
const _ignored = {
  'a', 'and', 'food', 'in', 'near', 'of', 'place', 'places', //
  'restaurant', 'restaurants', 'the', 'with',
};

// Splitting text into words is slow, and every letter that people type
// searches all dishes again. So we remember the words of each text.
final _savedWords = <String, List<String>>{};

/// "Grub-Shack, Café" becomes grub, shack, cafe.
List<String> wordsOf(String text) {
  if (_savedWords.length > 50000) _savedWords.clear(); // saves memory
  return _savedWords[text] ??= _split(text);
}

List<String> _split(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[éèê]'), 'e')
    .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)) // not a letter or number
    .where((word) => word.isNotEmpty)
    .toList();

/// The words that people really search for.
List<String> searchWordsOf(String query) =>
    wordsOf(query).where((word) => !_ignored.contains(word)).toList();

/// Is [search] one of the [words], or the start of one? So "burg" finds
/// "burger", but "latte" does not find "platter".
///
/// [allowSimilar] also accepts one wrong, missing or extra letter, and
/// "milkshake" for "shake". But "breakfast" is not "fast" food.
bool hasWord(List<String> words, String search, {bool allowSimilar = false}) {
  for (var i = 0; i < words.length; i++) {
    if (words[i].startsWith(search)) return true;
    if (search.startsWith(words[i])) {
      final rest = search.substring(words[i].length);
      // "burgers" also finds "burger", and "sandwiches" finds "sandwich"
      if (rest == 's' || rest == 'es') return true;
      // Written without a space: "grubshack" finds "grub shack"
      if (i + 1 < words.length && words[i + 1].startsWith(rest)) return true;
    }
    if (allowSimilar &&
        (isTypo(search, words[i]) ||
            words[i].length > 3 &&
                words[i] != 'fast' &&
                search.endsWith(words[i]))) {
      return true;
    }
  }
  return false;
}

/// True when every word of [query] is in [text]. An empty query matches
/// everything.
bool matchesSearch(String query, String text, {bool allowSimilar = false}) {
  final search = searchWordsOf(query);
  final words = wordsOf(text);
  return search.every(
        (word) => hasWord(words, word, allowSimilar: allowSimilar),
      ) ||
      hasWord(words, search.join()); // "cheese cake" finds "cheesecake"
}

/// One letter is different: "burgr" and "burger", or "kebab" and "kabab". The
/// first and last letters must be the same, or "fries" would find "fried".
bool isTypo(String a, String b) {
  final (short, long) = a.length <= b.length ? (a, b) : (b, a);
  if (short.length < 4 || long.length - short.length > 1) return false;
  if (a[0] != b[0] || a[a.length - 1] != b[b.length - 1]) return false;

  var i = 0;
  while (i < short.length && short[i] == long[i]) {
    i++;
  }
  // After the first difference, the rest must be the same
  final restOfShort = short.length == long.length ? i + 1 : i;
  return i == short.length ||
      short.substring(restOfShort) == long.substring(i + 1);
}
