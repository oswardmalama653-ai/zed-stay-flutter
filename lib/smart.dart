import 'package:flutter/material.dart';

import 'data.dart';
import 'home.dart';

/// Ideas borrowed from ticket apps: recent searches, side by side comparison, few-left notes, help.

/// Newest first, no repeats, five at most.
List<String> addRecent(List<String> old, String term) {
  final t = term.trim();
  if (t.length < 2) return old;
  return [t, ...old.where((o) => o.toLowerCase() != t.toLowerCase())].take(5).toList();
}

String roomsLabel(Me l) {
  if (l['unlimited'] == true) return 'Many rooms available';
  final n = l['rooms'];
  if (n == null) return '';
  if (n == 0) return 'Full';
  if (n is num && n <= 3) return 'Only $n ${n == 1 ? 'room' : 'rooms'} left';
  return '$n empty rooms';
}

class CompareScreen extends StatelessWidget {
  final List<Me> places;
  final String country;
  const CompareScreen({super.key, required this.places, required this.country});

  String text(Object? v) => v == null || '$v'.isEmpty ? '-' : '$v';

  @override
  Widget build(BuildContext context) {
    final cheapest = places.map((p) => p['price'] as num).reduce((a, b) => a < b ? a : b);
    final rows = <(String, String Function(Me))>[
      ('Price', (p) => '${money(p['price'] as num, country)} / ${p['per']}'
          '${p['price'] == cheapest ? '\nLowest price' : ''}'),
      ('Type', (p) => text(p['kind'])),
      ('Area', (p) => text([p['area'], p['town']].where((x) => x != null && x != '').join(', '))),
      ('Rooms', (p) => text(roomsLabel(p))),
      ('Walk to campus', (p) => p['walk'] == null ? '-' : '${p['walk']} min'),
      ('For', (p) => p['gender'] == null || p['gender'] == '' ? 'Anyone' : '${p['gender']} only'),
      ('Has', (p) => text(((p['amen'] ?? []) as List).join('\n'))),
    ];
    Widget cell(String s, {bool head = false}) => Padding(
          padding: const EdgeInsets.all(8),
          child: Text(s, style: head ? const TextStyle(fontWeight: FontWeight.w800) : null),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Compare places')),
      body: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(8),
          child: Table(
            defaultColumnWidth: const FixedColumnWidth(130),
            columnWidths: const {0: FixedColumnWidth(95)},
            border: TableBorder.all(color: Colors.black12),
            children: [
              TableRow(children: [cell(''), for (final p in places) cell('${p['name']}', head: true)]),
              for (final r in rows)
                TableRow(children: [cell(r.$1, head: true), for (final p in places) cell(r.$2(p))]),
            ],
          ),
        ),
      ),
    );
  }
}

const _questions = [
  ('How do I contact a landlord?',
      'Find a place and tap "Get contact". Your first 3 contacts are free. After that you need a Pass.'),
  ('Is it safe to pay rent or a deposit?',
      'Never send money before you have seen the room and met the owner. ZED STAY does not collect rent.'),
  ('What does "Verified landlord" mean?',
      'ZED STAY checked coded photos, a property document and a location that the landlord sent. '
          'It is not a visit and not a guarantee, so still see the room first.'),
  ('I paid. Why is it not switched on?',
      'We check each payment by hand, so it can take some hours. See "My payments and receipts" in the menu.'),
  ('Can I get my money back?',
      'If we do not switch on what you paid for, we return your money.'),
  ('How do I compare places?',
      'Under Find, tap "Compare" on two or three places, then tap the compare button at the bottom.'),
];

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Help and questions')),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          for (final q in _questions)
            Card(
              child: ExpansionTile(
                title: Text(q.$1),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [Text(q.$2)],
              ),
            ),
          const Padding(
            padding: EdgeInsets.all(8),
            child: SelectableText('Still stuck? Write to us: oswardmalama653@gmail.com'),
          ),
        ]),
      );
}
