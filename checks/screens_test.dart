import 'package:app/art.dart';
import 'package:app/landing.dart';
import 'package:app/welcome.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Fails if a screen overflows or throws on a small or a normal phone.
void main() {
  testWidgets('both drawings paint behind words', (t) async {
    for (final look in [0, 1]) {
      await t.pumpWidget(MaterialApp(
          home: Picture(file: photoLusaka, look: look, light: true, child: const Text('Words'))));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Words'), findsOneWidget);
    }
  });
  for (final size in const [Size(320, 640), Size(412, 900)]) {
    testWidgets('welcome fits $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(home: WelcomeScreen(onStart: (_) {})));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Get started'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('home fits $size and searches', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      Wish? got;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: Landing(name: 'Test User', student: true, onSearch: (w) => got = w))));
      await t.pump(const Duration(seconds: 1));
      await t.enterText(find.byType(TextField), 'Riverside');
      await t.tap(find.byTooltip('Search'));
      expect(got?.text, 'Riverside');
      await t.scrollUntilVisible(find.text('Stay safe'), 200,
          scrollable: find.byType(Scrollable).first);
    });
  }
}
