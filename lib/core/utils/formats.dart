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

/// "1,250" becomes 1250. Null when it is not a whole number.
int? parsePrice(String text) {
  final digits = text.replaceAll(RegExp('[, ]'), '');
  return RegExp(r'^\d{1,9}$').hasMatch(digits) ? int.parse(digits) : null;
}

/// "About 600 m away" or "About 2.3 km away".
String formatDistance(double km) {
  final hundredMeters = (km * 10).round();
  final distance = switch (hundredMeters) {
    0 => '100 m',
    < 10 => '${hundredMeters * 100} m',
    < 100 => '${(hundredMeters / 10).toStringAsFixed(1)} km',
    _ => '${km.round()} km',
  };
  return 'About $distance away';
}

/// "1 person" or "4 people".
String peopleText(int people) => people == 1 ? '1 person' : '$people people';

/// For example "28 Jan".
String formatDay(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${date.day} ${months[date.month - 1]}';
}

/// For example "28 Dec 2026".
String formatDate(DateTime date) => '${formatDay(date)} ${date.year}';

/// For example "28 Dec 2026, 4:55 PM".
String formatDateTime(DateTime date) =>
    '${formatDate(date)}, '
    '${formatMinutes(date.hour * 60 + date.minute)}';

/// "today", "yesterday" or "2 days ago". Counts calendar days, not 24 hours.
String daysAgo(DateTime date, DateTime now) {
  // UTC days always have 24 hours, so the difference is a whole number
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(date.year, date.month, date.day)).inDays;
  return switch (days) {
    <= 0 => 'today',
    1 => 'yesterday',
    _ => '$days days ago',
  };
}

/// Minutes after midnight as a time. 1410 becomes "11:30 PM".
String formatMinutes(int minutes) {
  final hour = minutes ~/ 60 % 24;
  final minute = (minutes % 60).toString().padLeft(2, '0');
  // 0 and 12 are both written as 12
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$hour12:$minute ${hour < 12 ? 'AM' : 'PM'}';
}

/// "Closed now • opens 11:00 AM", "... tomorrow 11:00 AM" or "... Fri 11:00 AM".
String closedNowText(DateTime? nextOpening, DateTime now) {
  if (nextOpening == null) return 'Closed now';
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  bool isOn(int daysAhead) =>
      DateTime(now.year, now.month, now.day + daysAhead) ==
      DateTime(nextOpening.year, nextOpening.month, nextOpening.day);
  final day = isOn(0)
      ? ''
      : isOn(1)
      ? 'tomorrow '
      : '${days[nextOpening.weekday - 1]} ';
  final time = formatMinutes(nextOpening.hour * 60 + nextOpening.minute);
  return 'Closed now • opens $day$time';
}

/// "Ayesha Khan" becomes "AK".
String initialsOf(String name) => name
    .split(' ')
    .where((word) => word.isNotEmpty)
    .take(2)
    // runes keeps special letters whole
    .map((word) => String.fromCharCode(word.runes.first).toUpperCase())
    .join();
