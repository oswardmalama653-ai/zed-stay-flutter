import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'home.dart';
import 'main.dart';
import 'pay.dart';
import 'widgets.dart';

FirebaseFirestore get _db => FirebaseFirestore.instance;

final _recorded = <String>{};

/// Notes once per person that they saw a listing ('seen') or opened its number ('opened').
Future<void> recordOnce(String what, Me listing, Me me) async {
  final id = '${listing['id']}_${me['id']}';
  if (listing['owner'] == null || listing['owner'] == me['id'] || !_recorded.add('$what/$id')) return;
  try {
    await _db.collection(what).doc(id).set({
      'listing': listing['id'],
      'host': listing['owner'],
      'owner': me['id'],
      'created': DateTime.now().millisecondsSinceEpoch,
    });
  } catch (_) {
    // already noted earlier, or offline: counting never gets in the person's way
  }
}

double averageStars(Iterable<int> stars) =>
    stars.isEmpty ? 0 : stars.reduce((a, b) => a + b) / stars.length;

final verifiedCache = <String, Future<bool>>{};

Future<bool> isVerified(String owner) => verifiedCache[owner] ??= () async {
      try {
        return (await _db.collection('verified').doc(owner).get()).exists;
      } catch (_) {
        verifiedCache.remove(owner);
        return false;
      }
    }();

class VerifiedBadge extends StatelessWidget {
  final String owner;
  const VerifiedBadge({super.key, required this.owner});
  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
      future: isVerified(owner),
      builder: (_, s) => s.data == true
          ? const Chip(
              avatar: Icon(Icons.verified_user, color: Colors.blue, size: 18),
              label: Text('Verified landlord'))
          : const SizedBox.shrink());
}

/// The landlord's numbers for one listing.
class StatsLine extends StatefulWidget {
  final Me listing;
  const StatsLine({super.key, required this.listing});
  @override
  State<StatsLine> createState() => _StatsState();
}

class _StatsState extends State<StatsLine> {
  late final Future<String> text = load();

  Future<String> load() async {
    try {
      Future<int?> count(String what) async => (await _db
              .collection(what)
              .where('listing', isEqualTo: widget.listing['id'])
              .where('host', isEqualTo: widget.listing['owner'])
              .count()
              .get())
          .count;
      return 'Seen by ${await count('seen')} people · ${await count('opened')} opened your number';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final until = widget.listing['paid_until'] as int?;
    return FutureBuilder<String>(
        future: text,
        builder: (_, s) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if ((s.data ?? '').isNotEmpty)
                  Text(s.data!, style: const TextStyle(fontWeight: FontWeight.w700)),
                if (until != null)
                  Text('Paid until ${day(until)}'),
              ]),
            ));
  }
}

String day(int ms) => DateTime.fromMillisecondsSinceEpoch(ms).toString().substring(0, 10);

class ReviewsScreen extends StatefulWidget {
  final Me listing, me;
  const ReviewsScreen({super.key, required this.listing, required this.me});
  @override
  State<ReviewsScreen> createState() => _ReviewsState();
}

class _ReviewsState extends State<ReviewsScreen> {
  List<QueryDocumentSnapshot<Map<String, dynamic>>> reviews = [];
  final text = TextEditingController();
  int stars = 0;
  bool loading = true, admin = false;
  bool get own => widget.listing['owner'] == widget.me['id'];
  String get mineId => '${widget.listing['id']}_${widget.me['id']}';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    await guard(() async {
      admin = (await _db.collection('admins').doc('${widget.me['id']}').get().then((d) => d.exists, onError: (_) => false));
      final r = await _db.collection('reviews').where('listing', isEqualTo: widget.listing['id']).get();
      reviews = r.docs..sort((a, b) => (b.data()['created'] as int).compareTo(a.data()['created'] as int));
    });
    if (mounted) setState(() => loading = false);
  }

  Future<void> send() async {
    if (stars == 0) return say('Tap the stars first.');
    try {
      await _db.collection('reviews').doc(mineId).set({
        'listing': widget.listing['id'],
        'owner': widget.me['id'],
        'name': '${widget.me['name']}'.trim().split(' ').first,
        'stars': stars,
        'text': text.text.trim(),
        'created': DateTime.now().millisecondsSinceEpoch,
      });
    } on FirebaseException catch (e) {
      return say(e.code == 'permission-denied'
          ? "Open this landlord's number first. Only people who did can review."
          : 'That did not work: ${e.message}');
    }
    text.clear();
    say('Thank you for your review.');
    await load();
  }

  Widget starsRow(int n) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 5; i++)
          Icon(i <= n ? Icons.star : Icons.star_border, color: Colors.orange, size: 20),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Reviews: ${widget.listing['name']}')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (loading) const LinearProgressIndicator(),
          if (!loading && reviews.isEmpty) const Text('No reviews yet.'),
          if (reviews.isNotEmpty)
            Text(
                '${averageStars(reviews.map((r) => r.data()['stars'] as int)).toStringAsFixed(1)} out of 5 from ${reviews.length}',
                style: Theme.of(context).textTheme.titleLarge),
          for (final r in reviews)
            Card(
              child: ListTile(
                title: Row(children: [starsRow(r.data()['stars'] as int), const SizedBox(width: 8), Flexible(child: Text('${r.data()['name']}'))]),
                subtitle: Text('${r.data()['text']}\n${day(r.data()['created'] as int)}'),
                trailing: r.data()['owner'] == widget.me['id'] || admin
                    ? IconButton(
                        tooltip: 'Delete review',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => guard(() async {
                              await r.reference.delete();
                              await load();
                            }))
                    : null,
              ),
            ),
          if (!own) ...[
            gap,
            const Text('Your review (water, power, safety, the landlord)'),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                    tooltip: '$i stars',
                    onPressed: () => setState(() => stars = i),
                    icon: Icon(i <= stars ? Icons.star : Icons.star_border, color: Colors.orange, size: 32)),
            ]),
            field(text, 'What was it like?', max: 300),
            FilledButton(onPressed: send, child: const Text('Send review')),
          ],
        ]),
      );
}

const _what = {
  'pass': 'Pass (contacts)',
  'listing': 'Listing fee',
  'business': 'Hotel or lodge fee',
  'featured': 'Featured',
  'visit': 'Visit for me',
  'verify': 'Landlord verification',
};

String receiptText(Map<String, dynamic> p) {
  final state = p['status'] == 'approved'
      ? 'RECEIVED'
      : p['status'] == 'rejected'
          ? 'NOT RECEIVED'
          : 'Waiting to be checked';
  return 'ZED STAY: ${_what[p['kind']] ?? p['kind']}, K${p['amount']}\n'
      'Reference: ${p['txn']}\nDate: ${day(p['created'] as int)}\nStatus: $state';
}

/// Everything this person said they paid, with its status.
class PaymentsScreen extends StatelessWidget {
  final Me me;
  const PaymentsScreen({super.key, required this.me});

  Future<List<Map<String, dynamic>>> load() async {
    final r = await _db.collection('payments').where('owner', isEqualTo: me['id']).get();
    return [for (final d in r.docs) d.data()]
      ..sort((a, b) => (b['created'] as int).compareTo(a['created'] as int));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('My payments and receipts')),
        body: FutureBuilder(
            future: load(),
            builder: (_, s) {
              if (s.hasError) return const Center(child: Text('Could not load. Check your internet.'));
              if (!s.hasData) return const Center(child: CircularProgressIndicator());
              if (s.data!.isEmpty) return const Center(child: Text('No payments yet.'));
              return ListView(padding: const EdgeInsets.all(12), children: [
                for (final p in s.data!)
                  Card(
                    child: ListTile(
                      title: Text(receiptText(p)),
                      trailing: IconButton(
                          tooltip: 'Copy receipt',
                          icon: const Icon(Icons.copy),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: receiptText(p)));
                            say('Receipt copied.');
                          }),
                    ),
                  ),
              ]);
            }),
      );
}

/// Owner only: give or take back the badge after checking their proof.
class VerifyLandlords extends StatefulWidget {
  const VerifyLandlords({super.key});
  @override
  State<VerifyLandlords> createState() => _VerifyState();
}

class _VerifyState extends State<VerifyLandlords> {
  final people = <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
  final done = <String>{};
  final paid = <String>{};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    await guard(() async {
      final all = await _db.collection('listings').orderBy('created', descending: true).limit(200).get();
      people.clear();
      for (final l in all.docs) {
        (people['${l.data()['owner']}'] ??= []).add(l);
      }
      final fees = await _db.collection('payments').where('kind', isEqualTo: 'verify').get();
      paid
        ..clear()
        ..addAll([for (final p in fees.docs) if (p.data()['status'] == 'approved') '${p.data()['owner']}']);
      done.clear();
      verifiedCache.clear();
      for (final id in people.keys) {
        if (await isVerified(id)) done.add(id);
      }
    });
    if (mounted) setState(() => loading = false);
  }

  Future<void> toggle(String id) async {
    final ref = _db.collection('verified').doc(id);
    await guard(() => done.contains(id)
        ? ref.delete()
        : ref.set({'at': DateTime.now().millisecondsSinceEpoch}));
    await load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Verify landlords')),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          const Text('First check the K$verifyFee under "Approve payments". Then tap the name to get their '
              'WhatsApp number and send them a new code. Check:\n'
              '- The code is in the gate photo and the room photo, and the photos match the listing.\n'
              '- The name on the bill or ownership paper matches the account and the payment. '
              'If it is a relative, call that person.\n'
              '- The location pin matches the map.\n'
              'Delete their photos after checking. The fee pays for the check, never for a pass mark. '
              'If anything does not match, do not verify and return the money.'),
          gap,
          if (loading) const LinearProgressIndicator(),
          if (!loading && people.isEmpty) const Text('No listings yet.'),
          for (final e in people.entries.toList()
              ..sort((a, b) => (paid.contains(b.key) && !done.contains(b.key) ? 1 : 0) -
                  (paid.contains(a.key) && !done.contains(a.key) ? 1 : 0)))
            Card(
              child: ListTile(
                title: Text('${e.value.first.data()['owner_name']}'
                    '${done.contains(e.key) ? '' : paid.contains(e.key) ? ' · PAID, send code' : ' · not paid'}'),
                subtitle: Text([for (final l in e.value) '${l.data()['name']}, ${l.data()['town']}'].join('\n')),
                trailing: TextButton(
                    onPressed: () => toggle(e.key), child: Text(done.contains(e.key) ? 'Remove' : 'Verify')),
                onTap: () => guard(() async {
                      final c = (await _db.collection('contacts').doc(e.value.first.id).get()).data();
                      say(c == null ? 'No number saved.' : 'Phone ${c['phone']}, WhatsApp ${c['whatsapp']}');
                    }),
              ),
            ),
        ]),
      );
}

/// On the landlord's screen: pay for the video-call check, or see that it is done.
class VerifyCard extends StatelessWidget {
  final Me me;
  final bool hasListing;
  const VerifyCard({super.key, required this.me, required this.hasListing});

  Widget card(BuildContext context, bool done) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.verified_user, color: Colors.blue, size: 36),
              title: Text(done ? 'You are verified' : 'Get verified'),
              subtitle: Text(done
                  ? 'Students see the badge on your properties.'
                  : hasListing
                      ? 'K$verifyFee, once. No visit, no video call.'
                      : 'Add your property first. Then you can ask to be verified.'),
            ),
            if (!done && hasListing)
              FilledButton(
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => PayScreen(me: me, kinds: const ['verify']))),
                  child: const Text('Start verification')),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
      future: isVerified('${me['id']}'), builder: (c, s) => card(c, s.data == true));
}
