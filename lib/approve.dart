import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'main.dart';
import 'widgets.dart';

/// A pass or a listing is paid for 30 days, a featured place for 7.
/// Paying early adds to the time that is left.
DateTime paidUntil(DateTime now, DateTime? current, int days) =>
    (current != null && current.isAfter(now) ? current : now).add(Duration(days: days));

const paymentNames = {
  'pass': 'Pass (contacts)',
  'listing': 'Listing fee',
  'business': 'Hotel or lodge fee',
  'featured': 'Featured',
  'visit': 'Visit for me',
  'verify': 'Landlord verification',
};

/// Only the owner can open this, and only the owner passes the database rules.
class ApproveScreen extends StatefulWidget {
  const ApproveScreen({super.key});
  @override
  State<ApproveScreen> createState() => _ApproveScreenState();
}

class _ApproveScreenState extends State<ApproveScreen> {
  final db = FirebaseFirestore.instance;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> waiting = [], expired = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    await guard(() async {
      final p = await db.collection('payments').orderBy('created', descending: true).limit(100).get();
      final e = await db
          .collection('listings')
          .where('paid_until', isLessThan: DateTime.now().millisecondsSinceEpoch)
          .get();
      waiting = p.docs.where((d) => d.data()['status'] == null).toList();
      expired = e.docs.where((d) => d.data()['approved'] == true).toList();
    });
    if (mounted) setState(() => loading = false);
  }

  Future<bool> sure(String question) async =>
      await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
                content: Text(question),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('No')),
                  FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Yes')),
                ],
              )) ==
      true;

  Future<void> accept(QueryDocumentSnapshot<Map<String, dynamic>> pay) async {
    final d = pay.data();
    final kind = '${d['kind']}';
    if (!await sure('Did K${d['amount']} with reference ${d['txn']} really arrive in your account?')) return;
    await guard(() async {
      if (kind == 'pass') {
        final ref = db.collection('passes').doc('${d['owner']}');
        final old = (await ref.get()).data()?['until'] as Timestamp?;
        await ref.set({'until': Timestamp.fromDate(paidUntil(DateTime.now(), old?.toDate(), 30))});
      } else if (kind != 'visit' && kind != 'verify') {
        final mine = (await db.collection('listings').where('owner', isEqualTo: d['owner']).get()).docs;
        if (!mounted) return;
        if (mine.isEmpty) return say('This person has no listing yet.');
        final chosen = await showDialog<QueryDocumentSnapshot<Map<String, dynamic>>>(
            context: context,
            builder: (c) => SimpleDialog(title: const Text('Which place did they pay for?'), children: [
                  for (final l in mine)
                    SimpleDialogOption(
                        onPressed: () => Navigator.pop(c, l),
                        child: Text('${l.data()['name']}, ${l.data()['town']} (K${l.data()['price']})')),
                ]));
        if (chosen == null) return;
        final now = DateTime.now();
        if (kind == 'featured') {
          await chosen.reference.update({'featured': true});
        } else {
          final old = chosen.data()['paid_until'] as int?;
          await chosen.reference.update({
            'approved': true,
            'paid_until': paidUntil(now, old == null ? null : DateTime.fromMillisecondsSinceEpoch(old), 30)
                .millisecondsSinceEpoch,
          });
        }
      }
      await pay.reference.update({'status': 'approved'});
      say(kind == 'visit'
          ? 'Marked as paid. Contact them to arrange the visit.'
          : kind == 'verify'
              ? 'Marked as paid. Now do the video call under "Verify landlords".'
              : 'Switched on.');
    });
    await load();
  }

  Future<void> reject(QueryDocumentSnapshot<Map<String, dynamic>> pay) async {
    if (!await sure('Reject this payment? Only do this if the money did not arrive.')) return;
    await guard(() => pay.reference.update({'status': 'rejected'}));
    await load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Approve payments'), actions: [
          IconButton(tooltip: 'Refresh', onPressed: load, icon: const Icon(Icons.refresh)),
        ]),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          const Text('Check your Airtel Money or bank account first. Never approve from a screenshot.'),
          gap,
          if (loading) const LinearProgressIndicator(),
          if (!loading && waiting.isEmpty) const Text('No payments waiting.'),
          for (final p in waiting)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${paymentNames[p.data()['kind']] ?? p.data()['kind']}: K${p.data()['amount']}',
                      style: Theme.of(context).textTheme.titleMedium),
                  Text('Reference: ${p.data()['txn']} (${p.data()['method'] == 'bank' ? 'bank' : 'mobile money'})'),
                  Text('${p.data()['name']}, WhatsApp ${p.data()['whatsapp']}'),
                  Text('Sent ${DateTime.fromMillisecondsSinceEpoch(p.data()['created'] as int).toString().substring(0, 16)}'),
                  Wrap(spacing: 8, children: [
                    FilledButton(onPressed: () => accept(p), child: const Text('Money received')),
                    TextButton(onPressed: () => reject(p), child: const Text('Reject')),
                  ]),
                ]),
              ),
            ),
          if (expired.isNotEmpty) ...[
            gap,
            Text('Time is over', style: Theme.of(context).textTheme.titleMedium),
            for (final l in expired)
              ListTile(
                title: Text('${l.data()['name']}, ${l.data()['town']}'),
                trailing: OutlinedButton(
                    onPressed: () => guard(() async {
                          await l.reference.update({'approved': false, 'featured': false});
                          await load();
                        }),
                    child: const Text('Switch off')),
              ),
          ],
        ]),
      );
}
