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

  /// For saving. Days are sent without a time, for example "2026-12-29".
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'discount_percent': discountPercent,
    'deal_type': type.code,
    'bank_name': bankName,
    'promo_code': promoCode,
    'starts_on': startsOn.toIso8601String().split('T').first,
    'ends_on': endsOn.toIso8601String().split('T').first,
  };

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
  bool isActiveOn(DateTime now) => stateOn(now) == DealState.active;

  DealState stateOn(DateTime now) {
    // Keep only the date, so a deal still counts for the whole last day
    final today = DateTime(now.year, now.month, now.day);
    if (today.isBefore(startsOn)) return DealState.upcoming;
    return today.isAfter(endsOn) ? DealState.ended : DealState.active;
  }
}

/// People see only active deals. Admins see all of them.
enum DealState { upcoming, active, ended }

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
