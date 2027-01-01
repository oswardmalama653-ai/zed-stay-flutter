import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'main.dart';
import 'widgets.dart';

const moneyFields = {
  'network': 'Mobile money network (for example Airtel or MTN)',
  'mobileName': 'Name on the mobile money number',
  'bank': 'Bank name',
  'accountName': 'Account holder name',
  'accountNumber': 'Account number',
  'branch': 'Branch (and sort code)',
};

DocumentReference<Map<String, dynamic>> get payDetails =>
    FirebaseFirestore.instance.collection('config').doc('payment');

/// Only the owner sees this screen, and only the owner can save (see the database rules).
class MoneyScreen extends StatefulWidget {
  const MoneyScreen({super.key});
  @override
  State<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends State<MoneyScreen> {
  final boxes = {for (final k in moneyFields.keys) k: TextEditingController()};

  @override
  void initState() {
    super.initState();
    guard(() async {
      final d = (await payDetails.get()).data() ?? {};
      for (final e in boxes.entries) {
        e.value.text = '${d[e.key] ?? ''}';
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Money settings')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('People who pay will see these details. Leave the bank fields empty to offer '
              'mobile money only. Never put a PIN or password here.'),
          gap,
          for (final e in moneyFields.entries) field(boxes[e.key]!, e.value, max: 60),
          FilledButton(
              onPressed: () => guard(() async {
                    await payDetails.set({for (final e in boxes.entries) e.key: e.value.text.trim()});
                    say('Saved.');
                  }),
              child: const Text('Save')),
        ]),
      );
}
