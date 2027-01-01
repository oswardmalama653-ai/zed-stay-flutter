import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'data.dart';
import 'home.dart';
import 'main.dart';
import 'widgets.dart';

class RequestsPage extends StatefulWidget {
  final Me me;
  const RequestsPage({super.key, required this.me});
  @override
  State<RequestsPage> createState() => _RequestsPageState();
}

class _RequestsPageState extends State<RequestsPage> {
  final where = TextEditingController(), budget = TextEditingController(), note = TextEditingController();
  List<Me> list = [];
  bool locked = false;
  bool get landlord => widget.me['role'] == 'landlord';
  String get country =>
      countries.containsKey(widget.me['country']) ? widget.me['country'] as String : 'Zambia';
  CollectionReference<Map<String, dynamic>> get db => FirebaseFirestore.instance.collection('requests');

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() => guard(() async {
        try {
          final s = landlord
              ? await db.limit(100).get()
              : await db.where('owner', isEqualTo: widget.me['id']).get();
          list = [for (final d in s.docs) {...d.data(), 'id': d.id}];
          locked = false;
        } on FirebaseException catch (e) {
          if (!landlord || e.code != 'permission-denied') rethrow;
          locked = true;
        }
        if (mounted) setState(() {});
      });

  Future<void> post() => guard(() async {
        if (where.text.trim().isEmpty) return say('Say where you need a room.');
        await db.add({
          'owner': widget.me['id'],
          'name': '${widget.me['name']}'.split(' ').first,
          'whatsapp': widget.me['whatsapp'],
          'country': country,
          'where': where.text.trim(),
          'budget': num.tryParse(budget.text) ?? 0,
          'note': note.text.trim(),
        });
        where.clear();
        budget.clear();
        note.clear();
        say('Request posted.');
        await load();
      });

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: load,
        child: ListView(padding: const EdgeInsets.all(12), children: [
          if (!landlord) ...[
            field(where, 'University, town or area', max: 80),
            field(budget, 'Highest price (${countries[country]!.currency})', type: TextInputType.number),
            field(note, 'Note', max: 160),
            const Text('Only landlords verified by ZED STAY can see your number.'),
            gap,
            FilledButton(onPressed: post, child: const Text('Post my request')),
            gap,
          ],
          if (locked) const Text('Room requests are shown after ZED STAY verifies you as a landlord.'),
          if (!locked && list.isEmpty) const Text('No requests yet.'),
          for (final q in list)
            Card(
              child: ListTile(
                title: Text('${q['name']} · ${q['where']}'),
                subtitle: Text('Up to ${money((q['budget'] ?? 0) as num, '${q['country']}')}\n${q['note'] ?? ''}'),
                isThreeLine: true,
                trailing: landlord
                    ? IconButton(
                        icon: const Icon(Icons.chat),
                        onPressed: () => open('https://wa.me/${digits('${q['whatsapp']}')}'))
                    : IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () => guard(() async {
                              await db.doc(q['id'] as String).delete();
                              await load();
                            })),
              ),
            ),
        ]),
      );
}
