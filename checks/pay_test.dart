import 'package:app/listing_card.dart';
import 'package:app/pay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a listing hides the number until it is unlocked', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListView(children: [
      ListingCard(
          listing: const {
            'id': 'x', 'name': 'Test House', 'price': 800, 'per': 'month',
            'phone': '+260971234567', 'whatsapp': '+260971234567',
          },
          me: const {'id': 'me', 'role': 'student'},
          onChanged: () async {}),
    ]))));
    expect(find.text('Get contact'), findsOneWidget);
    expect(find.textContaining('971234567'), findsNothing);
  });

  testWidgets('payment screen shows the number and amount on a small phone', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: PayScreen(me: {'id': 'me'}, kinds: ['pass', 'visit'])));
    expect(find.text('K30'), findsOneWidget);
    await t.scrollUntilVisible(find.text('I have paid'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('transaction ID'), findsWidgets);
    await t.scrollUntilVisible(find.text('Bank account'), -200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Bank account'));
    await t.pumpAndSettle();
    expect(find.textContaining('Bank payment is not set up'), findsOneWidget);
  });
}
