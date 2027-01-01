import 'package:app/data.dart';
import 'package:app/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every country accepts its own example number', () {
    final bad = [
      for (final e in countries.entries)
        if (e.value.dial.isNotEmpty && normalisePhone(e.value.example, e.key) == null) e.key
    ];
    expect(bad, isEmpty);
    expect(countries.length, greaterThan(190));
    expect(countries.keys.first, 'Zambia');
    expect(normalisePhone('097 1234567', 'Zambia'), '+260971234567');
    expect(feeText('France'), contains('K100 (about US\$'));
  });

  testWidgets('a country can be found by typing its name', (t) async {
    var chosen = 'Zambia';
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: countryPicker('My country', chosen, (v) => chosen = v))));
    await t.tap(find.text('Zambia'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'brazil');
    await t.pumpAndSettle();
    await t.tap(find.text('Brazil'));
    await t.pumpAndSettle();
    expect(chosen, 'Brazil');
  });
}
