import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'home.dart';
import 'main.dart';

const visitFee = 100; // kwacha

/// A student asks ZED STAY to go and look at a room for them.
Future<void> askVisit(BuildContext context, Me listing, Me me) async {
  final note = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Visit for me: K$visitFee'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Can\'t get there? ZED STAY visits the room and sends you photos and video. '
              'Nothing is charged now. We message you on WhatsApp to agree a day and the payment. '
              'We may not be able to visit every town.'),
          const SizedBox(height: 12),
          TextField(
              controller: note,
              maxLength: 160,
              decoration: const InputDecoration(labelText: 'What should we check? (optional)')),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send request')),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await FirebaseFirestore.instance.collection('visits').doc('${me['id']}_${listing['id']}').set({
      'owner': me['id'],
      'listing': listing['id'],
      'listing_name': '${listing['name']}',
      'name': '${me['name']}',
      'whatsapp': '${me['whatsapp']}',
      'note': note.text.trim(),
      'fee': visitFee,
      'created': DateTime.now().millisecondsSinceEpoch,
    });
    say('Request sent. We will message you on WhatsApp.');
  } on FirebaseException catch (e) {
    say(e.code == 'permission-denied'
        ? 'You may have asked for this room already.'
        : 'That did not work: ${e.message ?? e.code}');
  }
}
