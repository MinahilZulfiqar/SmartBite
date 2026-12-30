import 'package:flutter_test/flutter_test.dart';
import 'package:smartbite/core/utils/formats.dart';
import 'package:smartbite/data/models/opening_hours.dart';

void main() {
  // 30 December 2026 is a Wednesday
  DateTime at(int hour, [int day = 30]) => DateTime(2026, 12, day, hour);
  OpeningHours hours(List<int> days, {int open = 660, int close = 60}) =>
      OpeningHours({for (final day in days) day: (open: open, close: close)});
  String label(OpeningHours hours, DateTime now) =>
      closedNowText(hours.nextOpeningAfter(now), now);

  test('The next opening: today, tomorrow or another day', () {
    final daily = hours([1, 2, 3, 4, 5, 6, 7]); // 11 AM to 1 AM
    expect(label(daily, at(3)), 'Closed now • opens 11:00 AM');
    final lunch = hours([1, 2, 3, 4, 5, 6, 7], open: 720, close: 900);
    expect(label(lunch, at(20)), 'Closed now • opens tomorrow 12:00 PM');
    // Also over the end of the year
    expect(lunch.nextOpeningAfter(at(20, 31)), DateTime(2027, 1, 1, 12));
    expect(label(hours([5]), at(20)), 'Closed now • opens Fri 11:00 AM');
  });

  test('Open only today: the next opening is in a week', () {
    expect(hours([3]).nextOpeningAfter(at(20)), DateTime(2027, 1, 6, 11));
  });

  test('No hours: only "Closed now"', () {
    expect(label(const OpeningHours({}), at(20)), 'Closed now');
  });
}
