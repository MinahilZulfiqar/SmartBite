import 'deal.dart';

/// A deal with its restaurant, for the list of all deals.
class AdminDeal {
  const AdminDeal({
    required this.deal,
    required this.restaurantId,
    required this.restaurantName,
    required this.isPublished,
  });

  factory AdminDeal.fromJson(Map<String, dynamic> json) {
    final restaurant = json['restaurants'] as Map<String, dynamic>;
    return AdminDeal(
      deal: Deal.fromJson(json),
      restaurantId: restaurant['id'] as String,
      restaurantName: restaurant['name'] as String,
      isPublished: restaurant['status'] == 'published',
    );
  }

  final Deal deal;
  final String restaurantId;
  final String restaurantName;

  /// People do not see the deals of a draft restaurant.
  final bool isPublished;
}
