/// A special offer from one restaurant.
class Deal {
  const Deal({
    required this.id,
    required this.title,
    required this.startsOn,
    required this.endsOn,
    this.description,
    this.discountPercent,
    this.type = DealType.restaurant,
    this.bankName,
    this.promoCode,
  });

  factory Deal.fromJson(Map<String, dynamic> json) => Deal(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    discountPercent: json['discount_percent'] as int?,
    type: DealType.fromCode(json['deal_type'] as String),
    bankName: json['bank_name'] as String?,
    promoCode: json['promo_code'] as String?,
    startsOn: DateTime.parse(json['starts_on'] as String),
    endsOn: DateTime.parse(json['ends_on'] as String),
  );

  final String id;
  final String title;
  final String? description;

  /// Empty for deals without a percentage, such as "Buy 1 get 1".
  final int? discountPercent;

  final DealType type;
  final String? bankName; // only for bank card deals
  final String? promoCode; // only for SB Special deals

  final DateTime startsOn;
  final DateTime endsOn;

  /// We check this on the phone, not in the database, because saved data can
  /// be days old when the phone is offline.
  bool isActiveOn(DateTime now) {
    // Keep only the date, so a deal still counts for the whole last day
    final today = DateTime(now.year, now.month, now.day);
    return !today.isBefore(startsOn) && !today.isAfter(endsOn);
  }
}

/// [code] is the value in the database.
enum DealType {
  restaurant('restaurant'),
  sbSpecial('sb_special'), // a code for the restaurant's website
  bankCard('bank_card');

  const DealType(this.code);

  static DealType fromCode(String code) =>
      values.firstWhere((type) => type.code == code);

  final String code;
}
