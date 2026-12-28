// Small helpers that turn values into text for the screen.

/// 1250 becomes "Rs. 1,250".
String formatRupees(int amount) {
  // Puts a comma before every group of three digits
  final withCommas = amount.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]},',
  );
  return 'Rs. $withCommas';
}

/// For example "28 Jan".
String formatDay(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${date.day} ${months[date.month - 1]}';
}

/// "Ayesha Khan" becomes "AK".
String initialsOf(String name) => name
    .split(' ')
    .where((word) => word.isNotEmpty)
    .take(2)
    // runes keeps special letters whole
    .map((word) => String.fromCharCode(word.runes.first).toUpperCase())
    .join();
