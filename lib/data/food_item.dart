import 'package:flutter/material.dart';

enum FoodCategory { produce, dairy, protein, pantry, bakery, other }

extension FoodCategoryLabel on FoodCategory {
  String get label => switch (this) {
    FoodCategory.produce => 'Produce',
    FoodCategory.dairy => 'Dairy',
    FoodCategory.protein => 'Protein',
    FoodCategory.pantry => 'Pantry',
    FoodCategory.bakery => 'Bakery',
    FoodCategory.other => 'Other',
  };
  IconData get icon => switch (this) {
    FoodCategory.produce => Icons.eco_rounded,
    FoodCategory.dairy => Icons.icecream_rounded,
    FoodCategory.protein => Icons.egg_alt_rounded,
    FoodCategory.pantry => Icons.inventory_2_rounded,
    FoodCategory.bakery => Icons.bakery_dining_rounded,
    FoodCategory.other => Icons.kitchen_rounded,
  };
}

class FoodItem {
  const FoodItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.expiryDate,
    required this.price,
    this.location = 'Fridge',
    this.isConsumed = false,
    this.addedAt,
    this.consumedAt,
  });
  final String id, name, unit, location;
  final FoodCategory category;
  final double quantity, price;
  final DateTime expiryDate;
  final bool isConsumed;
  final DateTime? addedAt;
  final DateTime? consumedAt;

  int get daysLeft => DateTime(
    expiryDate.year,
    expiryDate.month,
    expiryDate.day,
  ).difference(DateTime.now().dateOnly).inDays;
  // Explainable score: urgency (0–70), category perishability (0–20), and
  // quantity pressure (0–10). It is a prioritization aid, not food-safety advice.
  int get riskScore {
    final urgency = daysLeft < 0
        ? 70
        : daysLeft == 0
        ? 65
        : daysLeft == 1
        ? 55
        : daysLeft <= 3
        ? 40
        : daysLeft <= 7
        ? 22
        : 5;
    final perishability = switch (category) {
      FoodCategory.produce => 18,
      FoodCategory.dairy => 16,
      FoodCategory.protein => 20,
      FoodCategory.bakery => 13,
      FoodCategory.pantry => 4,
      FoodCategory.other => 8,
    };
    final quantityPressure = quantity >= 5
        ? 10
        : quantity >= 3
        ? 7
        : quantity >= 2
        ? 4
        : 1;
    return (urgency + perishability + quantityPressure).clamp(0, 100);
  }

  Color get riskColor => riskScore >= 70
      ? const Color(0xFFDC6252)
      : riskScore >= 45
      ? const Color(0xFFE3A83E)
      : const Color(0xFF53A77C);
  FoodItem copyWith({
    String? name,
    FoodCategory? category,
    double? quantity,
    String? unit,
    DateTime? expiryDate,
    double? price,
    String? location,
    bool? isConsumed,
    DateTime? consumedAt,
  }) => FoodItem(
    id: id,
    name: name ?? this.name,
    category: category ?? this.category,
    quantity: quantity ?? this.quantity,
    unit: unit ?? this.unit,
    expiryDate: expiryDate ?? this.expiryDate,
    price: price ?? this.price,
    location: location ?? this.location,
    isConsumed: isConsumed ?? this.isConsumed,
    addedAt: addedAt,
    consumedAt: consumedAt ?? this.consumedAt,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category.name,
    'quantity': quantity,
    'unit': unit,
    'expiryDate': expiryDate.toIso8601String(),
    'price': price,
    'location': location,
    'isConsumed': isConsumed,
    'addedAt': addedAt?.toIso8601String(),
    'consumedAt': consumedAt?.toIso8601String(),
  };
  factory FoodItem.fromJson(Map<String, dynamic> json) => FoodItem(
    id: json['id'],
    name: json['name'],
    category: FoodCategory.values.firstWhere(
      (e) => e.name == json['category'],
      orElse: () => FoodCategory.other,
    ),
    quantity: (json['quantity'] as num).toDouble(),
    unit: json['unit'],
    expiryDate: DateTime.parse(json['expiryDate']),
    price: (json['price'] as num).toDouble(),
    location: json['location'] ?? 'Fridge',
    isConsumed: json['isConsumed'] ?? false,
    addedAt: json['addedAt'] == null
        ? null
        : DateTime.tryParse(json['addedAt']),
    consumedAt: json['consumedAt'] == null
        ? null
        : DateTime.tryParse(json['consumedAt']),
  );
}

extension DateOnly on DateTime {
  DateTime get dateOnly => DateTime(year, month, day);
}
