import 'package:app/add.dart';
import 'package:app/home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('back returns to the previous tab, then asks before leaving', (t) async {
    await t.pumpWidget(MaterialApp(
        home: HomeScreen(
            me: const {'id': 'u', 'name': 'Test User', 'role': 'landlord', 'country': 'Zambia'},
            onSignOut: () async {},
            onDeleted: () async {})));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Add property'));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(AddListing), findsOneWidget);

    await t.binding.handlePopRoute();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(AddListing), findsNothing);
    expect(find.text('Exit ZED STAY?'), findsNothing);

    await t.binding.handlePopRoute();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Exit ZED STAY?'), findsOneWidget);
    await t.tap(find.text('Stay'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Exit ZED STAY?'), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
