import 'package:app/alert.dart';
import 'package:app/listing_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const room = {
  'id': 'x', 'name': 'Test House', 'price': 800, 'per': 'month', 'country': 'Zambia',
  'town': 'Kitwe', 'whatsapp': '+260971234567', 'approved': true, 'created': 100,
};

void main() {
  test('alert counts only new rooms in town and budget', () {
    final rows = [Map<String, dynamic>.from(room)];
    expect(newMatches(rows, 'Kitwe', 900, 50).length, 1);
    expect(newMatches(rows, '', 900, 50).length, 1);
    expect(newMatches(rows, 'Lusaka', 900, 50), isEmpty);
    expect(newMatches(rows, 'Kitwe', 700, 50), isEmpty);
    expect(newMatches(rows, 'Kitwe', 900, 100), isEmpty);
  });

  testWidgets('a student sees the alert match and the visit offer', (t) async {
    SharedPreferences.setMockInitialValues({'alertMax': 900, 'alertTown': 'Kitwe', 'alertSince': 50});
    t.view.physicalSize = const Size(320, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListView(children: [
      RoomAlert(rows: [Map<String, dynamic>.from(room)], country: 'Zambia', onSearch: (_) {}),
      ListingCard(listing: room, me: const {'id': 'me', 'role': 'student'}, onChanged: () async {}),
    ]))));
    await t.pumpAndSettle();
    expect(find.text('1 new room matches'), findsOneWidget);
    await t.tap(find.text('Visit for me: K100'));
    await t.pumpAndSettle();
    expect(find.text('Send request'), findsOneWidget);
  });
}
