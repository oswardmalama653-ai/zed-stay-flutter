import 'package:app/add.dart';
import 'package:app/data.dart';
import 'package:app/home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> show(WidgetTester t, String role) async {
    t.view.physicalSize = const Size(320, 700);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        home: HomeScreen(
            me: {'id': 'u', 'name': 'Test User', 'role': role, 'country': 'Zambia'},
            onSignOut: () async {},
            onDeleted: () async {})));
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('landlord sees property tools and no search', (t) async {
    await show(t, 'landlord');
    expect(find.text('Advertise your place'), findsOneWidget);
    expect(find.text('Add property'), findsOneWidget);
    expect(find.text('What are you looking for?'), findsNothing);
    expect(find.text('Find'), findsNothing);
    await t.tap(find.text('Add a property'));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(AddListing), findsOneWidget);
  });

  testWidgets('student sees search and no upload', (t) async {
    await show(t, 'student');
    expect(find.text('What are you looking for?'), findsOneWidget);
    expect(find.text('Find'), findsOneWidget);
    expect(find.text('Add property'), findsNothing);
  });

  test('fee is K100 and about 4.44 US dollars', () {
    expect(feeText('Zambia'), startsWith('K100 (about US\$4.44'));
  });
}
