import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'palette.dart';
import '../data/food_item.dart';
import '../data/inventory_repository.dart';
import '../data/expiry_notification_service.dart';
import '../features/analytics/impact_charts.dart';

class WasteWiseApp extends StatelessWidget {
  const WasteWiseApp({
    super.key,
    required this.repository,
    this.supabaseClient,
    this.startupError,
    this.notifications,
  });
  final InventoryRepository repository;
  final SupabaseClient? supabaseClient;
  final String? startupError;
  final ExpiryNotificationService? notifications;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'WasteWise',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: canvas,
      colorScheme: ColorScheme.fromSeed(seedColor: green, surface: canvas),
      appBarTheme: const AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    ),
    home: SplashGate(
      repository: repository,
      supabaseClient: supabaseClient,
      startupError: startupError,
      notifications: notifications,
    ),
  );
}

class SplashGate extends StatefulWidget {
  const SplashGate({
    super.key,
    required this.repository,
    this.supabaseClient,
    this.startupError,
    this.notifications,
  });
  final InventoryRepository repository;
  final SupabaseClient? supabaseClient;
  final String? startupError;
  final ExpiryNotificationService? notifications;
  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool showApp = false;
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1300), () {
      if (mounted) setState(() => showApp = true);
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 450),
    child: showApp
        ? HomeShell(
            key: const ValueKey('home'),
            repository: widget.repository,
            supabaseClient: widget.supabaseClient,
            startupError: widget.startupError,
            notifications: widget.notifications,
          )
        : Scaffold(
            key: const ValueKey('splash'),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: green,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: const Icon(
                      Icons.eco_rounded,
                      color: Colors.white,
                      size: 42,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'WasteWise',
                    style: TextStyle(
                      color: ink,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.8,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Save Food. Save Money. Save the Planet.',
                    style: TextStyle(
                      color: ink.withValues(alpha: .62),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: green,
                    ),
                  ),
                ],
              ),
            ),
          ),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.repository,
    this.supabaseClient,
    this.startupError,
    this.notifications,
  });
  final InventoryRepository repository;
  final SupabaseClient? supabaseClient;
  final String? startupError;
  final ExpiryNotificationService? notifications;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  SupabaseClient? get supabaseClient => widget.supabaseClient;
  List<FoodItem> items = [];
  List<String> shopping = [];
  int tab = 0;
  bool loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      items = await widget.repository.load();
      shopping = await widget.repository.loadShopping();
      await widget.notifications?.scheduleAll(items);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load your saved pantry: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _save() async {
    await widget.repository.save(items);
    if (mounted) setState(() {});
  }

  void _put(FoodItem item) {
    final n = items.indexWhere((x) => x.id == item.id);
    if (n < 0) {
      items = [item, ...items];
    } else {
      items[n] = item;
    }
    _save();
    widget.notifications?.scheduleForItem(item);
  }

  void _remove(FoodItem item) {
    setState(() => items.removeWhere((x) => x.id == item.id));
    widget.repository.save(items);
    widget.notifications?.cancelForItem(item.id);
  }

  Future<void> _form([FoodItem? item]) async {
    final result = await showModalBottomSheet<FoodItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 620),
      builder: (_) => ItemForm(item: item),
    );
    if (result != null) _put(result);
  }

  @override
  Widget build(BuildContext context) {
    final views = [_home(), _pantry(), _recipes(), _shoppingView(), _impact()];
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: green,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.eco_rounded, color: Colors.white),
            ),
            const SizedBox(width: 10),
            const Text(
              'wastewise',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: ink,
                letterSpacing: -.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _account,
            icon: const CircleAvatar(
              radius: 16,
              backgroundColor: Color(0xFFE2EFE6),
              child: Icon(Icons.person_outline, color: green, size: 19),
            ),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  final content = Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: wide ? 1120 : 820),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(.015, 0),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: KeyedSubtree(
                          key: ValueKey(tab),
                          child: views[tab],
                        ),
                      ),
                    ),
                  );
                  if (!wide) return content;
                  return Row(
                    children: [
                      _desktopNavigation(),
                      const VerticalDivider(width: 1, thickness: 1),
                      Expanded(child: content),
                    ],
                  );
                },
              ),
            ),
      floatingActionButton: tab < 2 && MediaQuery.sizeOf(context).width >= 360
          ? FloatingActionButton.extended(
              onPressed: () => _form(),
              backgroundColor: green,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Add food'),
            )
          : null,
      bottomNavigationBar: MediaQuery.sizeOf(context).width < 900
          ? _mobileNavigation()
          : null,
    );
  }

  Widget _desktopNavigation() => Container(
    width: 248,
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(12, 20, 12, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 12, 18),
          child: Text(
            'WORKSPACE',
            style: TextStyle(
              color: ink.withValues(alpha: .45),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ),
        _navTile(0, Icons.grid_view_rounded, 'Overview'),
        _navTile(1, Icons.kitchen_outlined, 'My pantry'),
        _navTile(2, Icons.restaurant_menu_rounded, 'Recipes'),
        _navTile(3, Icons.shopping_basket_outlined, 'Shopping list'),
        _navTile(4, Icons.insights_rounded, 'Your impact'),
        const Spacer(),
        Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF3EB),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.eco_rounded, color: green),
              SizedBox(height: 10),
              Text(
                'A fresher routine',
                style: TextStyle(color: ink, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 5),
              Text(
                'Check your pantry before your next shop.',
                style: TextStyle(color: ink, fontSize: 12, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _navTile(int index, IconData icon, String label) {
    final selected = tab == index;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: ListTile(
        selected: selected,
        selectedTileColor: const Color(0xFFEAF3EB),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Icon(
          icon,
          color: selected ? green : ink.withValues(alpha: .62),
        ),
        title: Text(
          label,
          style: TextStyle(
            color: selected ? green : ink.withValues(alpha: .75),
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        onTap: () => setState(() => tab = index),
      ),
    );
  }

  Widget _mobileNavigation() => NavigationBar(
    selectedIndex: tab,
    onDestinationSelected: (value) => setState(() => tab = value),
    backgroundColor: Colors.white,
    indicatorColor: const Color(0xFFE5F1E8),
    destinations: const [
      NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'Home'),
      NavigationDestination(
        icon: Icon(Icons.kitchen_outlined),
        label: 'Pantry',
      ),
      NavigationDestination(
        icon: Icon(Icons.restaurant_menu_rounded),
        label: 'Recipes',
      ),
      NavigationDestination(
        icon: Icon(Icons.shopping_basket_outlined),
        label: 'Shopping',
      ),
      NavigationDestination(
        icon: Icon(Icons.insights_rounded),
        label: 'Impact',
      ),
    ],
  );

  Widget _heading(String title, String subtitle, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: ink,
                  letterSpacing: -.8,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: TextStyle(
                  color: ink.withValues(alpha: .58),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
  Widget _home() {
    final active = items.where((i) => !i.isConsumed).toList();
    final soon = active.where((i) => i.daysLeft <= 3).toList()
      ..sort((a, b) => b.riskScore.compareTo(a.riskScore));
    final used = items.where((i) => i.isConsumed).toList();
    final saved = used.fold<double>(0, (sum, i) => sum + i.price);
    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: [
        _heading(
          'Good morning, Alex',
          'A little planning goes a long way 🌿',
          trailing: Text(
            DateFormat('EEE, MMM d').format(DateTime.now()),
            style: const TextStyle(color: green, fontWeight: FontWeight.w700),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: green,
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFF237B55), Color(0xFF3B9A6C)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Your food deserves\na second chance.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.18,
                        ),
                      ),
                    ),
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.spa_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _hero('${active.length}', 'items in pantry'),
                    ),
                    const SizedBox(width: 16),
                    Expanded(child: _hero('${soon.length}', 'use soon')),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: active.isEmpty
                        ? 0
                        : (active.length -
                                  active
                                      .where((i) => i.riskScore >= 65)
                                      .length) /
                              active.length,
                    minHeight: 7,
                    backgroundColor: Colors.white24,
                    color: const Color(0xFFC6EE9D),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${active.where((i) => i.riskScore >= 65).length} items need a little attention',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
          child: Row(
            children: [
              Expanded(
                child: _metric(
                  Icons.savings_outlined,
                  '\$${saved.toStringAsFixed(0)}',
                  'saved so far',
                  const Color(0xFFE8F3E9),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _metric(
                  Icons.favorite_border,
                  '${used.length}',
                  'items rescued',
                  const Color(0xFFFFF1E6),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _metric(
                  Icons.warning_amber_rounded,
                  '${active.where((i) => i.riskScore >= 65).length}',
                  'high risk',
                  const Color(0xFFFFECE8),
                ),
              ),
            ],
          ),
        ),
        _section('Use these first', 'See all', () => setState(() => tab = 1)),
        if (soon.isEmpty)
          _empty(
            'Looking good!',
            'Nothing is close to expiring right now.',
            Icons.check_circle_outline,
          )
        else
          ...soon.take(3).map(_foodTile),
        _section('Quick actions', '', null),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              _action(
                Icons.restaurant,
                'Find a recipe',
                () => setState(() => tab = 2),
              ),
              const SizedBox(width: 10),
              _action(
                Icons.add_shopping_cart,
                'Shopping list',
                () => setState(() => tab = 3),
              ),
            ],
          ),
        ),
        _section(
          'Recently added',
          'View pantry',
          () => setState(() => tab = 1),
        ),
        ...items.take(2).map(_foodTile),
      ],
    );
  }

  Widget _hero(String a, String b) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        a,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 23,
          fontWeight: FontWeight.w800,
        ),
      ),
      Text(b, style: const TextStyle(color: Colors.white70, fontSize: 12)),
    ],
  );
  Widget _metric(IconData icon, String value, String label, Color bg) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: green, size: 18),
            const SizedBox(height: 9),
            Text(
              value,
              style: const TextStyle(
                color: ink,
                fontWeight: FontWeight.w800,
                fontSize: 19,
              ),
            ),
            Text(label, style: const TextStyle(color: ink, fontSize: 10)),
          ],
        ),
      );
  Widget _section(String title, String action, VoidCallback? onTap) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
        ),
        if (action.isNotEmpty)
          TextButton(
            onPressed: onTap,
            child: Text(
              action,
              style: const TextStyle(color: green, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    ),
  );
  Widget _action(IconData icon, String label, VoidCallback tap) => Expanded(
    child: InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Row(
          children: [
            Icon(icon, color: green, size: 20),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  color: ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _foodTile(FoodItem i) => Card(
    margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: _foodIcon(i),
      title: Text(
        i.name,
        style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
      ),
      subtitle: Text(
        '${i.quantity} ${i.unit} · ${i.daysLeft < 0
            ? 'Expired ${i.daysLeft.abs()}d ago'
            : i.daysLeft == 0
            ? 'Expires today'
            : '${i.daysLeft} days left'}',
        style: TextStyle(
          color: i.riskColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: Text(
        '\$${i.price.toStringAsFixed(2)}',
        style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
      ),
      onTap: () => _form(i),
    ),
  );
  Widget _foodIcon(FoodItem i) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: const Color(0xFFEAF3EB),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(i.category.icon, color: green),
  );
  Widget _pantry() => Column(
    children: [
      _heading(
        'Your pantry',
        '${items.where((i) => !i.isConsumed).length} items · keep an eye on freshness',
        trailing: IconButton(
          onPressed: _riskInfo,
          icon: const Icon(Icons.info_outline, color: green),
        ),
      ),
      Expanded(
        child: InventoryView(
          items: items,
          onEdit: _form,
          onDelete: _remove,
          onConsume: (i) {
            _put(i.copyWith(isConsumed: true, consumedAt: DateTime.now()));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${i.name} marked as used — nice save!')),
            );
          },
        ),
      ),
    ],
  );
  Widget _recipes() {
    final pantry = items
        .where((i) => !i.isConsumed)
        .map((i) => i.name.toLowerCase())
        .toSet();
    final recipes = <(String, List<String>, int, String)>[
      (
        'Spinach & avo toast',
        ['spinach', 'avocado', 'bread'],
        15,
        'Quick lunch',
      ),
      (
        'Creamy tomato pasta',
        ['tomato', 'milk', 'spinach'],
        25,
        'Comfort food',
      ),
      (
        'Green goddess bowl',
        ['spinach', 'avocado', 'rice'],
        20,
        'Fresh & bright',
      ),
      (
        'Yogurt breakfast toast',
        ['yogurt', 'bread', 'avocado'],
        10,
        'Breakfast',
      ),
    ];
    final ranked =
        recipes
            .map(
              (r) => (
                r,
                r.$2
                    .where(
                      (x) => pantry.any((p) => p.contains(x) || x.contains(p)),
                    )
                    .toList(),
              ),
            )
            .toList()
          ..sort((a, b) => b.$2.length.compareTo(a.$2.length));
    return Column(
      children: [
        _heading(
          'Cook something lovely',
          'Recipes matched to what you already have',
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F3E9),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Text(
                  'Recipes are ranked by ingredient matches. Add pantry items for better ideas.',
                  style: TextStyle(color: ink),
                ),
              ),
              const SizedBox(height: 12),
              ...ranked.map(
                (entry) => Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F3E9),
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: const Icon(Icons.restaurant, color: green),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.$1.$1,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: ink,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    '${entry.$1.$3} min · ${entry.$1.$4}',
                                    style: TextStyle(
                                      color: ink.withValues(alpha: .6),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${entry.$2.length}/${entry.$1.$2.length}',
                              style: const TextStyle(
                                color: green,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Uses: ${entry.$1.$2.join(' · ')}',
                          style: TextStyle(
                            color: ink.withValues(alpha: .7),
                            fontSize: 12,
                          ),
                        ),
                        if (entry.$2.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              'You have: ${entry.$2.join(', ')}',
                              style: const TextStyle(
                                color: green,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _shoppingView() => Column(
    children: [
      _heading(
        'Shopping list',
        'Plan ahead, waste less',
        trailing: IconButton(
          onPressed: _addShopping,
          icon: const Icon(Icons.add_circle, color: green, size: 28),
        ),
      ),
      Expanded(
        child: shopping.isEmpty
            ? _empty(
                'Your list is clear',
                'Add anything you need on your next grocery run.',
                Icons.shopping_basket_outlined,
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
                children: [
                  ...shopping.asMap().entries.map(
                    (e) => Card(
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      child: CheckboxListTile(
                        value: false,
                        activeColor: green,
                        title: Text(
                          e.value,
                          style: const TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        secondary: IconButton(
                          onPressed: () {
                            setState(() => shopping.removeAt(e.key));
                            widget.repository.saveShopping(shopping);
                          },
                          icon: const Icon(Icons.close, color: Colors.black38),
                        ),
                        onChanged: (_) {
                          setState(() => shopping.removeAt(e.key));
                          widget.repository.saveShopping(shopping);
                        },
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      setState(() => shopping.clear());
                      widget.repository.saveShopping(shopping);
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Clear list'),
                  ),
                ],
              ),
      ),
    ],
  );
  Widget _impact() {
    final used = items.where((item) => item.isConsumed).toList();
    final saved = used.fold<double>(0, (sum, item) => sum + item.price);
    final urgent = items
        .where((item) => !item.isConsumed && item.riskScore >= 70)
        .length;
    return Column(
      children: [
        _heading(
          'Your impact',
          'Small choices add up to a lighter footprint 🌱',
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: green,
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF237B55), Color(0xFF3B9A6C)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Food value you rescued',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '\$${saved.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${used.length} items enjoyed · ${items.length} tracked',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _metric(
                      Icons.favorite_border,
                      '${used.length}',
                      'items rescued',
                      const Color(0xFFE8F3E9),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _metric(
                      Icons.priority_high,
                      '$urgent',
                      'high risk now',
                      const Color(0xFFFFECE8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              WeeklySavingsChart(items: items),
              const SizedBox(height: 14),
              PantryRiskChart(items: items),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'How the risk score works',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: ink,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _score(
                        'Expiry urgency',
                        '0–70 points',
                        'Closer to or past the expiry date means higher urgency.',
                      ),
                      _score(
                        'Food type',
                        '0–20 points',
                        'Protein and fresh produce are more perishable.',
                      ),
                      _score(
                        'Quantity',
                        '0–10 points',
                        'Larger quantities get a small priority bump.',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'This score helps you decide what to use first. It is not a food-safety assessment.',
                        style: TextStyle(
                          color: ink.withValues(alpha: .6),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _score(String a, String b, String c) => Padding(
    padding: const EdgeInsets.only(bottom: 11),
    child: Row(
      children: [
        const Icon(Icons.circle, size: 7, color: green),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      a,
                      style: const TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    b,
                    style: const TextStyle(
                      color: green,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              Text(
                c,
                style: TextStyle(
                  color: ink.withValues(alpha: .6),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _empty(String title, String detail, IconData icon) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: green, size: 42),
          const SizedBox(height: 13),
          Text(
            title,
            style: const TextStyle(
              color: ink,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: TextStyle(color: ink.withValues(alpha: .6)),
          ),
        ],
      ),
    ),
  );
  Future<void> _addShopping() async {
    final c = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add to your list'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. Oat milk'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (value != null && value.trim().isNotEmpty) {
      setState(() => shopping.add(value.trim()));
      await widget.repository.saveShopping(shopping);
    }
  }

  void _riskInfo() => showDialog(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('About risk scores'),
      content: const Text(
        'Each food score combines expiry urgency (0–70), perishability by category (0–20), and quantity (0–10). This is a prioritization aid.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Got it'),
        ),
      ],
    ),
  );
  void _account() => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              supabaseClient?.auth.currentUser == null
                  ? 'WasteWise guest'
                  : 'Your WasteWise account',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              supabaseClient?.auth.currentUser?.email ??
                  'Your pantry is saved on this device.',
            ),
            ListTile(
              leading: const Icon(Icons.lock_outline, color: green),
              title: Text(
                supabaseClient?.auth.currentUser == null
                    ? 'Sign in / create account'
                    : 'Switch account',
              ),
              subtitle: Text(
                supabaseClient == null
                    ? 'Cloud sync is not configured'
                    : 'Sync your pantry with Supabase',
              ),
              onTap: () {
                Navigator.pop(c);
                _authDialog();
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.notifications_active_outlined,
                color: green,
              ),
              title: const Text('Expiry reminders'),
              subtitle: const Text('Set a heads-up before food expires'),
              onTap: () {
                Navigator.pop(c);
                _notificationSettings();
              },
            ),
            if (supabaseClient?.auth.currentUser != null)
              ListTile(
                leading: const Icon(Icons.logout, color: green),
                title: const Text('Sign out'),
                onTap: () async {
                  await supabaseClient!.auth.signOut();
                  if (c.mounted) Navigator.pop(c);
                  await _load();
                },
              ),
            if (widget.startupError != null)
              ListTile(
                leading: const Icon(Icons.cloud_off, color: Colors.orange),
                title: const Text('Using local demo mode'),
                subtitle: Text(widget.startupError!),
              ),
          ],
        ),
      ),
    ),
  );

  Future<void> _notificationSettings() async {
    final service = widget.notifications;
    if (service == null) return;
    var enabled = await service.isEnabled;
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, refresh) => AlertDialog(
          title: const Text('Expiry reminders'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  kIsWeb
                      ? 'Allow browser notifications for a quick test alert. Browsers do not deliver scheduled reminders when WasteWise is closed.'
                      : defaultTargetPlatform == TargetPlatform.linux
                      ? 'Linux desktop can show a test alert. The system does not support scheduled notifications.'
                      : 'WasteWise can remind you at 9:00 AM the day before an item expires. You can change this any time.',
                  style: TextStyle(
                    color: ink.withValues(alpha: .7),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enable reminders'),
                  value: enabled,
                  activeTrackColor: green,
                  onChanged: (value) async {
                    if (value) {
                      final granted = await service.enable(items);
                      if (!mounted || !dialogContext.mounted) return;
                      refresh(() => enabled = granted);
                      if (!granted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Notification permission was not granted.',
                            ),
                          ),
                        );
                      }
                    } else {
                      await service.disable();
                      if (mounted && dialogContext.mounted) {
                        refresh(() => enabled = false);
                      }
                    }
                  },
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: enabled
                      ? () => service.showTestNotification()
                      : null,
                  icon: const Icon(Icons.notifications_outlined),
                  label: const Text('Send a test notification'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  void _authDialog() {
    var mode = 'Sign in';
    var busy = false;
    final name = TextEditingController();
    final email = TextEditingController();
    final password = TextEditingController();
    final formKey = GlobalKey<FormState>();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          scrollable: true,
          title: Text(mode == 'Forgot password' ? 'Reset password' : mode),
          content: SizedBox(
            width: 380,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (mode == 'Create account') ...[
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Name'),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Enter your name'
                          : null,
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) => v == null || !v.contains('@')
                        ? 'Enter a valid email'
                        : null,
                  ),
                  if (mode != 'Forgot password') ...[
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: password,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Password'),
                      validator: (v) => v == null || v.length < 6
                          ? 'Use at least 6 characters'
                          : null,
                    ),
                  ],
                  if (mode == 'Sign in')
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () =>
                            refresh(() => mode = 'Forgot password'),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    supabaseClient == null
                        ? 'Demo mode is ready. Add Supabase project details to enable account sync.'
                        : 'Sign in to keep your pantry and shopping list in Supabase.',
                    style: TextStyle(
                      color: ink.withValues(alpha: .6),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy
                  ? null
                  : () {
                      Navigator.pop(dialogContext);
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text('Continuing in guest mode'),
                        ),
                      );
                    },
              child: const Text('Guest mode'),
            ),
            if (mode != 'Forgot password')
              TextButton(
                onPressed: busy
                    ? null
                    : () => refresh(
                        () => mode = mode == 'Sign in'
                            ? 'Create account'
                            : 'Sign in',
                      ),
                child: Text(mode == 'Sign in' ? 'Create account' : 'Sign in'),
              ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      if (supabaseClient == null) {
                        if (!mounted || !dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Demo mode is active. Add Supabase project details to enable accounts.',
                            ),
                          ),
                        );
                        return;
                      }
                      refresh(() => busy = true);
                      try {
                        var message = 'Signed in. Your pantry is syncing.';
                        if (mode == 'Sign in') {
                          await supabaseClient!.auth.signInWithPassword(
                            email: email.text.trim(),
                            password: password.text,
                          );
                        } else if (mode == 'Create account') {
                          final response = await supabaseClient!.auth.signUp(
                            email: email.text.trim(),
                            password: password.text,
                            data: {'display_name': name.text.trim()},
                          );
                          if (response.session == null) {
                            message =
                                'Check your email to confirm your account, then sign in.';
                          }
                        } else {
                          await supabaseClient!.auth.resetPasswordForEmail(
                            email.text.trim(),
                          );
                          message = 'Password reset email sent.';
                        }
                        if (!mounted || !dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        ScaffoldMessenger.of(
                          this.context,
                        ).showSnackBar(SnackBar(content: Text(message)));
                        if (mode != 'Forgot password' &&
                            supabaseClient!.auth.currentSession != null) {
                          await _load();
                        }
                      } catch (error) {
                        if (!mounted || !dialogContext.mounted) return;
                        refresh(() => busy = false);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text('Supabase sign-in failed: $error'),
                          ),
                        );
                      }
                    },
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(mode == 'Forgot password' ? 'Send link' : mode),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      name.dispose();
      email.dispose();
      password.dispose();
    });
  }
}

class InventoryView extends StatefulWidget {
  const InventoryView({
    super.key,
    required this.items,
    required this.onEdit,
    required this.onDelete,
    required this.onConsume,
  });
  final List<FoodItem> items;
  final ValueChanged<FoodItem> onEdit, onDelete, onConsume;
  @override
  State<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<InventoryView> {
  String query = '', filter = 'All';
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filters = [
      'All',
      'At risk',
      ...FoodCategory.values.map((e) => e.label),
    ];
    final visible =
        widget.items
            .where(
              (i) =>
                  !i.isConsumed &&
                  i.name.toLowerCase().contains(query.toLowerCase()),
            )
            .where(
              (i) =>
                  filter == 'All' ||
                  (filter == 'At risk' && i.riskScore >= 45) ||
                  i.category.label == filter,
            )
            .toList()
          ..sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            controller: search,
            onChanged: (v) => setState(() => query = v),
            decoration: const InputDecoration(
              hintText: 'Search your pantry',
              prefixIcon: Icon(Icons.search),
              suffixIcon: Icon(Icons.tune),
            ),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            children: filters
                .map(
                  (f) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: filter == f,
                      selectedColor: const Color(0xFFDDEDE0),
                      onSelected: (_) => setState(() => filter = f),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? const Center(
                  child: Text(
                    'No food found. Try another search or add an item.',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: visible.length,
                  itemBuilder: (ctx, n) {
                    final i = visible[n];
                    return Dismissible(
                      key: ValueKey(i.id),
                      background: _swipe(
                        green,
                        Icons.check,
                        Alignment.centerLeft,
                      ),
                      secondaryBackground: _swipe(
                        const Color(0xFFDC6252),
                        Icons.delete_outline,
                        Alignment.centerRight,
                      ),
                      confirmDismiss: (direction) async {
                        if (direction == DismissDirection.startToEnd) {
                          widget.onConsume(i);
                          return false;
                        }
                        return true;
                      },
                      onDismissed: (_) => widget.onDelete(i),
                      child: Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 5,
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 5,
                          ),
                          leading: Container(
                            width: 45,
                            height: 45,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF3EB),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(i.category.icon, color: green),
                          ),
                          title: Text(
                            i.name,
                            style: const TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${i.quantity} ${i.unit} · ${i.location} · \$${i.price.toStringAsFixed(2)}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              Row(
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 7,
                                    color: i.riskColor,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    i.daysLeft < 0
                                        ? 'Expired ${i.daysLeft.abs()} days ago'
                                        : i.daysLeft == 0
                                        ? 'Expires today'
                                        : '${i.daysLeft} days left',
                                    style: TextStyle(
                                      color: i.riskColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Risk ${i.riskScore}',
                                    style: TextStyle(
                                      color: ink.withValues(alpha: .5),
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (v) {
                              if (v == 'edit') widget.onEdit(i);
                              if (v == 'use') widget.onConsume(i);
                              if (v == 'delete') widget.onDelete(i);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'use',
                                child: Text('Mark used'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _swipe(Color color, IconData icon, Alignment align) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
    alignment: align,
    padding: const EdgeInsets.symmetric(horizontal: 24),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Icon(icon, color: Colors.white),
  );
}

class ItemForm extends StatefulWidget {
  const ItemForm({super.key, this.item});
  final FoodItem? item;
  @override
  State<ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends State<ItemForm> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController name, quantity, unit, price, location;
  late DateTime expiry;
  late FoodCategory category;
  @override
  void initState() {
    super.initState();
    final item = widget.item;
    name = TextEditingController(text: item?.name ?? '');
    quantity = TextEditingController(text: item?.quantity.toString() ?? '1');
    unit = TextEditingController(text: item?.unit ?? 'pcs');
    price = TextEditingController(text: item?.price.toString() ?? '0');
    location = TextEditingController(text: item?.location ?? 'Fridge');
    expiry = item?.expiryDate ?? DateTime.now().add(const Duration(days: 7));
    category = item?.category ?? FoodCategory.produce;
  }

  @override
  void dispose() {
    name.dispose();
    quantity.dispose();
    unit.dispose();
    price.dispose();
    location.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fields = <Widget>[
      Text(
        widget.item == null ? 'Add to your pantry' : 'Edit food item',
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: ink,
        ),
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: name,
        decoration: const InputDecoration(labelText: 'Food name'),
        validator: (v) =>
            v == null || v.trim().isEmpty ? 'Add a food name' : null,
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<FoodCategory>(
        initialValue: category,
        decoration: const InputDecoration(labelText: 'Category'),
        items: FoodCategory.values
            .map((e) => DropdownMenuItem(value: e, child: Text(e.label)))
            .toList(),
        onChanged: (v) => setState(() => category = v!),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: quantity,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Quantity'),
              validator: (v) {
                final n = double.tryParse(v ?? '');
                return n == null || n <= 0
                    ? 'Enter an amount above zero'
                    : null;
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: unit,
              decoration: const InputDecoration(labelText: 'Unit'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Price'),
              validator: (v) {
                final n = double.tryParse(v ?? '');
                return n == null || n < 0 ? 'Enter a valid price' : null;
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: location,
              decoration: const InputDecoration(labelText: 'Storage location'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Card(
        child: ListTile(
          leading: const Icon(Icons.event_outlined, color: green),
          title: const Text('Best before / expiry'),
          subtitle: Text(DateFormat('EEE, MMM d, yyyy').format(expiry)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: expiry,
              firstDate: DateTime.now().subtract(const Duration(days: 3650)),
              lastDate: DateTime.now().add(const Duration(days: 3650)),
            );
            if (date != null) setState(() => expiry = date);
          },
        ),
      ),
      const SizedBox(height: 14),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.all(15),
          ),
          onPressed: _submit,
          icon: const Icon(Icons.check),
          label: Text(widget.item == null ? 'Save food item' : 'Update item'),
        ),
      ),
    ];
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
        decoration: const BoxDecoration(
          color: canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: fields,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (!formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      FoodItem(
        id: widget.item?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: name.text.trim(),
        category: category,
        quantity: double.parse(quantity.text),
        unit: unit.text.trim(),
        expiryDate: expiry,
        price: double.parse(price.text),
        location: location.text.trim().isEmpty
            ? 'Fridge'
            : location.text.trim(),
        addedAt: widget.item?.addedAt ?? DateTime.now(),
      ),
    );
  }
}
