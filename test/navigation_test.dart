import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wastewise/app/wastewise_app.dart';
import 'package:wastewise/data/food_item.dart';
import 'package:wastewise/data/inventory_repository.dart';

class _MemoryRepository implements InventoryRepository {
  @override
  Future<List<FoodItem>> load() async => [];
  @override
  Future<void> save(List<FoodItem> items) async {}
  @override
  Future<List<String>> loadShopping() async => [];
  @override
  Future<void> saveShopping(List<String> entries) async {}
}

Future<void> _openApp(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  await tester.pumpWidget(WasteWiseApp(repository: _MemoryRepository()));
  await tester.pump(const Duration(milliseconds: 1500));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('mobile navigation switches sections', (tester) async {
    await _openApp(tester, const Size(390, 844));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Good morning, Alex'), findsOneWidget);
    expect(
      tester.takeException(),
      isNull,
      reason: 'home screen should fit a phone',
    );
    await tester.tap(find.text('Recipes'));
    await tester.pumpAndSettle();
    expect(find.text('Cook something lovely'), findsOneWidget);
    final exception = tester.takeException();
    if (exception != null) {
      if (exception is FlutterError) {
        for (final diagnostic in exception.diagnostics) {
          debugPrint(diagnostic.toDescription());
        }
      }
    }
    expect(exception, isNull);
  });

  testWidgets('desktop sidebar switches sections', (tester) async {
    await _openApp(tester, const Size(1280, 900));
    expect(find.text('WORKSPACE'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.text('Shopping list').first);
    await tester.pumpAndSettle();
    expect(find.text('Your list is clear'), findsOneWidget);
    await tester.tap(find.text('Your impact'));
    await tester.pumpAndSettle();
    expect(find.text('Food value rescued'), findsOneWidget);
    expect(find.text('Pantry freshness'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact phone layout has no horizontal overflow', (
    tester,
  ) async {
    await _openApp(tester, const Size(320, 720));
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.byIcon(Icons.insights_rounded));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      4,
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.text('Pantry freshness'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
