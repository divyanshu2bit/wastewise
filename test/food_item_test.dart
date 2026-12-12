import 'package:flutter_test/flutter_test.dart';
import 'package:wastewise/data/food_item.dart';

void main() {
  group('FoodItem risk score', () {
    test('score increases as expiry approaches', () {
      final now = DateTime.now();
      FoodItem make(int days) => FoodItem(
        id: '$days',
        name: 'Spinach',
        category: FoodCategory.produce,
        quantity: 1,
        unit: 'bag',
        expiryDate: now.add(Duration(days: days)),
        price: 2,
      );
      expect(make(1).riskScore, greaterThan(make(10).riskScore));
    });

    test('score remains within the documented 0–100 range', () {
      final item = FoodItem(
        id: 'x',
        name: 'Chicken',
        category: FoodCategory.protein,
        quantity: 20,
        unit: 'packs',
        expiryDate: DateTime.now().subtract(const Duration(days: 4)),
        price: 8,
      );
      expect(item.riskScore, inInclusiveRange(0, 100));
    });

    test('item survives JSON round trip', () {
      final item = FoodItem(
        id: 'x',
        name: 'Milk',
        category: FoodCategory.dairy,
        quantity: 1.5,
        unit: 'L',
        expiryDate: DateTime(2026, 12, 20),
        price: 3.25,
        location: 'Fridge',
      );
      final decoded = FoodItem.fromJson(item.toJson());
      expect(decoded.name, item.name);
      expect(decoded.category, item.category);
      expect(decoded.quantity, item.quantity);
      expect(decoded.expiryDate, item.expiryDate);
    });
  });
}
