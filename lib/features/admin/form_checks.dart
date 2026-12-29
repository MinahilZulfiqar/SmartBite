import '../../data/models/map_point.dart';

// Checks for the admin forms. They return a message if something is wrong, or
// null if the value is fine. The database has the same rules, so a mistake
// here could never save wrong data.

String? checkName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Please enter the name';
  if (name.length > 120) return 'Please use at most 120 letters';
  return null;
}

String? checkArea(String? value) =>
    (value ?? '').trim().isEmpty ? 'Please enter the area' : null;

/// Whole rupees, for example "1250" or "1,250".
String? checkPrice(String? value) {
  final price = parsePrice(value ?? '');
  if (price == null || price <= 0) return 'Please enter the price in rupees';
  if (price > 100000) return 'This price looks too high. Please check it.';
  return null;
}

/// Null when it is not a whole number.
int? parsePrice(String text) {
  final digits = text.replaceAll(RegExp('[, ]'), '');
  return RegExp(r'^\d{1,9}$').hasMatch(digits) ? int.parse(digits) : null;
}

String? checkDealTitle(String? value) =>
    _checkText(value, 'Please enter the title', 120);

String? checkBankName(String? value) =>
    _checkText(value, 'Please enter the bank name', 60);

String? checkPromoCode(String? value) =>
    _checkText(value, 'Please enter the promo code', 40);

String? _checkText(String? value, String emptyMessage, int maxLength) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return emptyMessage;
  return text.length > maxLength
      ? 'Please use at most $maxLength letters'
      : null;
}

/// Empty is fine, because "Buy 1 get 1" has no percentage.
String? checkPercent(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final percent = RegExp(r'^\d{1,3}$').hasMatch(text) ? int.parse(text) : 0;
  return percent >= 1 && percent <= 100
      ? null
      : 'Please enter a whole number from 1 to 100';
}

/// The same day is fine, for a deal of one day.
String? checkEndDate(DateTime start, DateTime? end) {
  if (end == null) return 'Please choose the end date';
  return end.isBefore(start)
      ? 'The end date cannot be before the start date'
      : null;
}

/// Empty is fine, because not every restaurant shares its number.
String? checkPhone(String? value) {
  final phone = value?.trim() ?? '';
  if (phone.isEmpty) return null;
  final isAllowed = RegExp(r'^\+?[0-9 ()-]{7,20}$').hasMatch(phone);
  final digits = phone.replaceAll(RegExp('[^0-9]'), '').length;
  return isAllowed && digits >= 7
      ? null
      : 'Please enter a real number, for example 042 3576 0000';
}

/// Empty is fine. We need the point only for the map.
String? checkMapPoint(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final point = MapPoint.parse(text);
  if (point == null) {
    return 'Please enter two numbers with a comma, for example 31.5110, 74.3510';
  }
  if (point.isInLahore) return null;
  return MapPoint(point.longitude, point.latitude).isInLahore
      ? 'The two numbers are swapped. The one near 31 comes first.'
      : 'This point is not in Lahore. Please check it.';
}

/// "website" is not allowed here, because the app uses that word to find the
/// restaurant's own website.
String? checkAppName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Please enter the name of the app';
  if (name.length > 60) return 'Please use a shorter name';
  if (name.toLowerCase().contains('website')) {
    return 'For a website, choose "Restaurant website" above';
  }
  return null;
}

String? checkUrl(String? value) {
  if ((value ?? '').trim().isEmpty) return 'Please enter the link';
  final link = completeUrl(value!);
  final uri = Uri.tryParse(link);
  final isLink =
      uri != null &&
      (uri.isScheme('https') || uri.isScheme('http')) &&
      RegExp(r'^[^.\s]+(\.[^.\s]+)+$').hasMatch(uri.host) &&
      !link.contains(' ');
  return isLink
      ? null
      : 'Please enter a full link, such as https://example.com';
}

/// Adds "https://" when only "example.com/menu" was typed.
String completeUrl(String text) {
  final link = text.trim();
  return link.contains('://') ? link : 'https://$link';
}

/// "BBQ, Karahi, bbq" becomes [BBQ, Karahi].
List<String> splitCuisines(String text) {
  final seen = <String>{};
  return [
    for (final part in text.split(','))
      if (part.trim().isNotEmpty && seen.add(part.trim().toLowerCase()))
        part.trim(),
  ];
}
