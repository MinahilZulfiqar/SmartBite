/// The opening and closing time of one day, in minutes after midnight.
typedef DayHours = ({int open, int close});

/// When a restaurant is open on each day of the week. All times are kept as
/// minutes after midnight, because numbers are easy to compare.
class OpeningHours {
  const OpeningHours(this._days);

  /// The database sends {"mon": {"open": "12:00", "close": "23:30"}, ...}.
  /// A day that is missing means closed on that day.
  factory OpeningHours.fromJson(Map<String, dynamic> json) => OpeningHours({
    for (final (index, day) in _dayNames.indexed)
      if (json[day] case {'open': String open, 'close': String close})
        index + 1: (open: _minutes(open), close: _minutes(close)),
  });

  /// The same format as the database, for saving.
  Map<String, dynamic> toJson() => {
    for (final (index, day) in _dayNames.indexed)
      if (_days[index + 1] case final hours?)
        day: {'open': _time(hours.open), 'close': _time(hours.close)},
  };

  static const _dayNames = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

  // The key is Dart's weekday number: 1 is Monday, 7 is Sunday
  final Map<int, DayHours> _days;

  /// A copy of all open days, for the admin form.
  Map<int, DayHours> get days => {..._days};

  /// True when nobody has added the hours yet.
  bool get isUnknown => _days.isEmpty;

  /// Null when it is closed the whole day.
  DayHours? onDayOf(DateTime date) => _days[date.weekday];

  bool isOpenAt(DateTime now) => openPeriodAt(now) != null;

  /// The hours that are running right now, or null when it is closed.
  DayHours? openPeriodAt(DateTime now) {
    final minute = now.hour * 60 + now.minute;
    final today = _days[now.weekday];
    final yesterday = _days[now.weekday == 1 ? 7 : now.weekday - 1];

    // A closing time that is not later than the opening time is after midnight
    if (today != null && minute >= today.open) {
      final closesAfterMidnight = today.close <= today.open;
      if (closesAfterMidnight || minute < today.close) return today;
    }
    // At 00:30 a place can still be open from yesterday evening
    if (yesterday != null &&
        yesterday.close <= yesterday.open &&
        minute < yesterday.close) {
      return yesterday;
    }
    return null;
  }

  /// 1410 becomes "23:30".
  static String _time(int minutes) =>
      '${'${minutes ~/ 60}'.padLeft(2, '0')}:'
      '${'${minutes % 60}'.padLeft(2, '0')}';

  /// "23:30" becomes 1410.
  static int _minutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}
