import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'food_item.dart';

abstract interface class InventoryRepository {
  Future<List<FoodItem>> load();
  Future<void> save(List<FoodItem> items);
  Future<List<String>> loadShopping();
  Future<void> saveShopping(List<String> entries);
}

/// Local demo implementation, used whenever there is no signed-in Supabase user.
class LocalInventoryRepository implements InventoryRepository {
  static const _key = 'wastewise.inventory.v1';
  static const _shoppingKey = 'wastewise.shopping.v1';
  late SharedPreferences _prefs;
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  @override
  Future<List<FoodItem>> load() async {
    final raw = _prefs.getString(_key);
    if (raw == null) {
      final demo = _demoItems();
      await save(demo);
      return demo;
    }
    try {
      return (jsonDecode(raw) as List)
          .map((e) => FoodItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      final demo = _demoItems();
      await save(demo);
      return demo;
    }
  }

  @override
  Future<void> save(List<FoodItem> items) async =>
      _prefs.setString(_key, jsonEncode(items.map((e) => e.toJson()).toList()));
  @override
  Future<List<String>> loadShopping() async =>
      _prefs.getStringList(_shoppingKey) ?? [];
  @override
  Future<void> saveShopping(List<String> entries) async =>
      _prefs.setStringList(_shoppingKey, entries);
  List<FoodItem> _demoItems() {
    final now = DateTime.now().dateOnly;
    return [
      FoodItem(
        id: 'demo-1',
        name: 'Avocados',
        category: FoodCategory.produce,
        quantity: 3,
        unit: 'pcs',
        expiryDate: now.add(const Duration(days: 1)),
        price: 4.50,
        location: 'Counter',
        addedAt: now,
      ),
      FoodItem(
        id: 'demo-2',
        name: 'Whole milk',
        category: FoodCategory.dairy,
        quantity: 1,
        unit: 'L',
        expiryDate: now.add(const Duration(days: 2)),
        price: 2.20,
        addedAt: now,
      ),
      FoodItem(
        id: 'demo-3',
        name: 'Baby spinach',
        category: FoodCategory.produce,
        quantity: 1,
        unit: 'bag',
        expiryDate: now.add(const Duration(days: 3)),
        price: 3.50,
        addedAt: now,
      ),
      FoodItem(
        id: 'demo-4',
        name: 'Sourdough bread',
        category: FoodCategory.bakery,
        quantity: 1,
        unit: 'loaf',
        expiryDate: now.add(const Duration(days: 5)),
        price: 4.00,
        addedAt: now,
      ),
      FoodItem(
        id: 'demo-5',
        name: 'Greek yogurt',
        category: FoodCategory.dairy,
        quantity: 2,
        unit: 'cups',
        expiryDate: now.add(const Duration(days: 7)),
        price: 3.25,
        addedAt: now,
      ),
      FoodItem(
        id: 'demo-6',
        name: 'Cherry tomatoes',
        category: FoodCategory.produce,
        quantity: 1,
        unit: 'box',
        expiryDate: now.add(const Duration(days: 10)),
        price: 3.75,
        addedAt: now,
      ),
      FoodItem(
        id: 'demo-7',
        name: 'Brown rice',
        category: FoodCategory.pantry,
        quantity: 1,
        unit: 'bag',
        expiryDate: now.add(const Duration(days: 180)),
        price: 5.25,
        addedAt: now,
      ),
    ];
  }
}
