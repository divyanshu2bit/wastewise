import 'package:supabase_flutter/supabase_flutter.dart';
import 'food_item.dart';
import 'inventory_repository.dart';

class SupabaseConfig {
  const SupabaseConfig._();
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static bool get isConfigured =>
      url.startsWith('https://') && publishableKey.isNotEmpty;
}

class SupabaseInventoryRepository implements InventoryRepository {
  SupabaseInventoryRepository(this.client);
  final SupabaseClient client;

  String get _userId =>
      client.auth.currentUser?.id ??
      (throw StateError('Sign in before using cloud storage.'));

  @override
  Future<List<FoodItem>> load() async {
    final rows = await client
        .from('food_items')
        .select()
        .eq('user_id', _userId)
        .order('expiry_date');
    return rows.map((row) => _fromRow(row)).toList();
  }

  @override
  Future<void> save(List<FoodItem> items) async {
    final userId = _userId;
    final existing = await client
        .from('food_items')
        .select('id')
        .eq('user_id', userId);
    final ids = items.map((item) => item.id).toSet();
    for (final row in existing) {
      final oldId = row['id'] as String;
      if (!ids.contains(oldId)) {
        await client
            .from('food_items')
            .delete()
            .eq('user_id', userId)
            .eq('id', oldId);
      }
    }
    if (items.isNotEmpty) {
      await client
          .from('food_items')
          .upsert(
            items.map((item) => _toRow(item, userId)).toList(),
            onConflict: 'user_id,id',
          );
    }
  }

  @override
  Future<List<String>> loadShopping() async {
    final rows = await client
        .from('shopping_items')
        .select('label')
        .eq('user_id', _userId)
        .order('position');
    return rows.map((row) => row['label'] as String).toList();
  }

  @override
  Future<void> saveShopping(List<String> entries) async {
    final userId = _userId;
    await client.from('shopping_items').delete().eq('user_id', userId);
    if (entries.isNotEmpty) {
      await client.from('shopping_items').insert([
        for (var index = 0; index < entries.length; index++)
          {'user_id': userId, 'label': entries[index], 'position': index},
      ]);
    }
  }

  Map<String, dynamic> _toRow(FoodItem item, String userId) => {
    'id': item.id,
    'user_id': userId,
    'name': item.name,
    'category': item.category.name,
    'quantity': item.quantity,
    'unit': item.unit,
    'expiry_date': _date(item.expiryDate),
    'price': item.price,
    'location': item.location,
    'is_consumed': item.isConsumed,
    'added_at': item.addedAt?.toIso8601String(),
    'consumed_at': item.consumedAt?.toIso8601String(),
  };

  FoodItem _fromRow(Map<String, dynamic> row) => FoodItem(
    id: row['id'] as String,
    name: row['name'] as String,
    category: FoodCategory.values.firstWhere(
      (category) => category.name == row['category'],
      orElse: () => FoodCategory.other,
    ),
    quantity: (row['quantity'] as num).toDouble(),
    unit: row['unit'] as String,
    expiryDate: DateTime.parse(row['expiry_date'] as String),
    price: (row['price'] as num).toDouble(),
    location: (row['location'] as String?) ?? 'Fridge',
    isConsumed: (row['is_consumed'] as bool?) ?? false,
    addedAt: row['added_at'] == null
        ? null
        : DateTime.tryParse(row['added_at'] as String),
    consumedAt: row['consumed_at'] == null
        ? null
        : DateTime.tryParse(row['consumed_at'] as String),
  );

  String _date(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

/// Uses cloud storage after authentication and local demo storage for guests.
class SupabaseInventoryRouter implements InventoryRepository {
  SupabaseInventoryRouter({
    required this.local,
    required this.cloud,
    required this.client,
  });
  final InventoryRepository local;
  final InventoryRepository cloud;
  final SupabaseClient client;
  InventoryRepository get _active =>
      client.auth.currentSession == null ? local : cloud;

  @override
  Future<List<FoodItem>> load() => _active.load();
  @override
  Future<void> save(List<FoodItem> items) => _active.save(items);
  @override
  Future<List<String>> loadShopping() => _active.loadShopping();
  @override
  Future<void> saveShopping(List<String> entries) =>
      _active.saveShopping(entries);
}
