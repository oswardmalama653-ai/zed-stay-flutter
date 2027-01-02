import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'home.dart';
import 'main.dart';
import 'pay.dart';
import 'trust.dart';
import 'widgets.dart';

/// Shows a landlord's number after a free unlock or with a Pass.
class ContactBar extends StatefulWidget {
  final Me listing, me;
  const ContactBar({super.key, required this.listing, required this.me});
  @override
  State<ContactBar> createState() => _ContactBarState();
}

class _ContactBarState extends State<ContactBar> {
  Map<String, dynamic>? contact;
  bool busy = false;

  Future<Map<String, dynamic>?> read(String id) async {
    try {
      final d = await FirebaseFirestore.instance.collection('contacts').doc(id).get();
      if (!d.exists) say('This landlord has not added a number yet.');
      return d.data();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }

  Future<void> get() async {
    setState(() => busy = true);
    await guard(() async {
      final id = widget.listing['id'] as String;
      var found = await read(id);
      if (found == null) {
        final ref = FirebaseFirestore.instance.collection('unlocks').doc(widget.me['id'] as String);
        final used = List<String>.from(((await ref.get()).data()?['ids'] ?? []) as List);
        if (used.contains(id)) return; // already unlocked, and there is no number
        if (used.length >= freeContacts) {
          if (mounted) {
            await Navigator.push(context,
                MaterialPageRoute(builder: (_) => PayScreen(me: widget.me, kinds: const ['pass'])));
          }
          return;
        }
        if (!mounted) return;
        final left = freeContacts - used.length;
        final yes = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Use a free contact?'),
            content: Text('You have $left of $freeContacts free contacts left. After that a Pass is K$passFee a month.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Show number')),
            ],
          ),
        );
        if (yes != true) return;
        await ref.set({
          'ids': [...used, id]
        });
        found = await read(id);
      }
      if (found != null) await recordOnce('opened', widget.listing, widget.me);
      if (mounted) setState(() => contact = found);
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = contact;
    if (c == null) {
      return FilledButton.icon(
          onPressed: busy ? null : get,
          icon: const Icon(Icons.lock_open, size: 18),
          label: const Text('Get contact'));
    }
    final text = Uri.encodeComponent('Hello, I saw ${widget.listing['name']} on ZED STAY. Is it still available?');
    return Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      SelectableText('Phone: ${c['phone']}   WhatsApp: ${c['whatsapp']}'),
      FilledButton(
          onPressed: () => open('https://wa.me/${digits('${c['whatsapp']}')}?text=$text'),
          child: const Text('WhatsApp')),
      OutlinedButton(onPressed: () => open('tel:${c['phone']}'), child: const Text('Call')),
    ]);
  }
}
