import 'package:app/listing_card.dart';
import 'package:app/privacy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('card shows badges and share on a small phone', (t) async {
    t.view.physicalSize = const Size(320, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ListView(children: [
      ListingCard(
          listing: const {
            'id': 'x', 'name': 'Test House', 'price': 800, 'per': 'month', 'country': 'Zambia',
            'town': 'Kitwe', 'whatsapp': '+260971234567', 'featured': true, 'checked': true,
          },
          me: const {'id': 'me'},
          onSave: () {},
          onChanged: () async {}),
    ]))));
    expect(find.text('Featured'), findsOneWidget);
    expect(find.text('Checked by ZED STAY'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
  });

  testWidgets('privacy screen opens', (t) async {
    await t.pumpWidget(const MaterialApp(home: PrivacyScreen()));
    expect(find.text('What we keep'), findsOneWidget);
  });
}
