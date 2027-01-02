import 'package:app/search.dart';
import 'package:app/smart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> place(String id, int price, int rooms) => {
      'id': id, 'name': 'House $id', 'price': price, 'per': 'month', 'approved': true,
      'country': 'Zambia', 'town': 'Kitwe', 'rooms': rooms, 'amen': <String>[],
    };

void main() {
  test('recent searches and few-left notes', () {
    expect(addRecent(['Riverside'], 'riverside'), ['riverside']);
    expect(addRecent(['a1', 'b1', 'c1', 'd1', 'e1'], 'f1'), ['f1', 'a1', 'b1', 'c1', 'd1']);
    expect(addRecent(['a1'], ' '), ['a1']);
    expect(roomsLabel({'rooms': 1}), 'Only 1 room left');
    expect(roomsLabel({'rooms': 0}), 'Full');
    expect(roomsLabel({'rooms': 9}), '9 empty rooms');
  });

  testWidgets('two places can be compared on a small phone', (t) async {
    SharedPreferences.setMockInitialValues({'recent': ['Riverside']});
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SearchPage(
                me: const {'id': 'me', 'country': 'Zambia'},
                rows: [place('a', 500, 2), place('b', 900, 5)],
                saved: const {},
                onRefresh: () async {},
                onSave: (_) {}))));
    await t.pumpAndSettle();
    expect(find.text('Riverside'), findsOneWidget);
    final list = find.byType(Scrollable).first;
    for (final done in [1, 2]) {
      final chip = find.widgetWithText(FilterChip, 'Compare');
      await t.scrollUntilVisible(find.text('House ${done == 1 ? 'a' : 'b'}'), 200, scrollable: list);
      final target = find.descendant(
          of: find.ancestor(of: find.text('House ${done == 1 ? 'a' : 'b'}'), matching: find.byType(Card)),
          matching: chip);
      await t.ensureVisible(target);
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
    }
    await t.tap(find.text('Compare 2 places'));
    await t.pumpAndSettle();
    expect(find.textContaining('Lowest price'), findsOneWidget);
  });

  testWidgets('help screen answers a question', (t) async {
    await t.pumpWidget(const MaterialApp(home: HelpScreen()));
    await t.tap(find.text('How do I compare places?'));
    await t.pumpAndSettle();
    expect(find.textContaining('two or three places'), findsOneWidget);
  });
}
