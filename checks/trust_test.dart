import 'package:app/pay.dart';
import 'package:app/trust.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('average stars and receipt text', () {
    expect(averageStars([]), 0);
    expect(averageStars([5, 4]), 4.5);
    final r = {'kind': 'listing', 'amount': 100, 'txn': 'MP123456', 'created': 0};
    expect(receiptText(r), contains('Waiting to be checked'));
    expect(receiptText({...r, 'status': 'approved'}), contains('RECEIVED'));
  });

  testWidgets('verification costs K50 and explains the proof on a small phone', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: PayScreen(me: {'id': 'me'}, kinds: ['verify'])));
    expect(find.text('K50'), findsOneWidget);
    expect(find.textContaining('No visit and no video call'), findsOneWidget);
    await t.scrollUntilVisible(find.text('I have paid'), 200, scrollable: find.byType(Scrollable).first);
  });
}
