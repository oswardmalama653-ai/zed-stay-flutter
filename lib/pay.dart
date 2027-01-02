import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'home.dart';
import 'main.dart';
import 'money.dart';
import 'widgets.dart';

const payNumber = '0775995572'; // +260775995572

/// The same reference typed with spaces, dots or small letters counts as one.
String txnKey(String typed) => typed.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
const passFee = 30, listingFee = 100, featuredFee = 50, businessFee = 250, verifyFee = 50;
const freeContacts = 3;

const verifySteps = 'How verification works. No visit and no video call:\n'
    '1. Pay K$verifyFee from a mobile money or bank account in your own name, and type the reference below.\n'
    '2. We send a code to your WhatsApp number.\n'
    '3. Write the code on paper. Send us a photo of it at your gate and another inside a room.\n'
    '4. Send a photo of a ZESCO or water bill, rates receipt or ownership paper for the property.\n'
    '5. Send your location pin while you are at the property.\n'
    'Do not send your NRC. If we cannot verify you, we return your K$verifyFee.';

/// kind -> (what is bought, kwacha)
const products = <String, (String, int)>{
  'pass': ('Pass: unlimited landlord contacts, 1 month', passFee),
  'listing': ('Property listing, 1 month', listingFee),
  'business': ('Hotel or lodge membership, 1 month', businessFee),
  'featured': ('Featured listing, 1 week', featuredFee),
  'visit': ('Visit for me, after we agree a day', 100),
  'verify': ('Landlord verification, once', verifyFee),
};

/// Prices, and where to report a mobile money payment.
class PayScreen extends StatefulWidget {
  final Me? me;
  final List<String> kinds;
  const PayScreen({super.key, this.me, required this.kinds});
  @override
  State<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends State<PayScreen> {
  final txn = TextEditingController();
  late String kind = widget.kinds.first;
  bool busy = false, byBank = false;
  Map<String, dynamic> details = {};

  @override
  void initState() {
    super.initState();
    if (widget.me != null) loadDetails();
  }

  Future<void> loadDetails() async {
    try {
      final d = (await payDetails.get()).data();
      if (d != null && mounted) setState(() => details = d);
    } catch (_) {
      // offline: mobile money is still shown
    }
  }

  String detail(String key) => '${details[key] ?? ''}'.trim();

  Future<void> send() async {
    final id = txn.text.trim();
    final key = txnKey(id);
    if (key.length < 6) return say('Type the transaction ID or bank reference.');
    setState(() => busy = true);
    await guard(() async {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      batch.set(db.collection('payments').doc(), {
        'owner': widget.me!['id'],
        'kind': kind,
        'amount': products[kind]!.$2,
        'txn': id,
        'method': byBank ? 'bank' : 'mobile',
        'name': '${widget.me!['name']}',
        'whatsapp': '${widget.me!['whatsapp']}',
        'created': DateTime.now().millisecondsSinceEpoch,
      });
      batch.set(db.collection('txns').doc(key), {'owner': widget.me!['id']});
      try {
        await batch.commit();
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') rethrow;
        return say('We could not accept this reference. It may already have been used.');
      }
      txn.clear();
      say('Thank you. We check the payment and then switch it on.');
    });
    if (mounted) setState(() => busy = false);
  }

  Widget copyable(String text, String done) =>
      Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
        SelectableText(text, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        IconButton(
            tooltip: 'Copy',
            icon: const Icon(Icons.copy),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              say(done);
            }),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Prices and payment')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          for (final k in widget.kinds)
            Card(
              color: widget.me != null && k == kind ? const Color(0xFFFFF0D6) : Colors.white,
              child: ListTile(
                title: Text(products[k]!.$1),
                trailing: Text('K${products[k]!.$2}',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                onTap: () => setState(() => kind = k),
              ),
            ),
          const Text('Searching is free. Your first $freeContacts landlord contacts are free.'),
          if (kind == 'verify') ...[gap, const Text(verifySteps)],
          if (widget.me != null) ...[
            gap,
            SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Mobile money'), icon: Icon(Icons.phone_android)),
                  ButtonSegment(value: true, label: Text('Bank account'), icon: Icon(Icons.account_balance)),
                ],
                selected: {byBank},
                onSelectionChanged: (v) => setState(() => byBank = v.first)),
            gap,
            if (!byBank) ...[
              Text('1. Send K${products[kind]!.$2} by mobile money to:',
                  style: Theme.of(context).textTheme.titleMedium),
              copyable(payNumber, 'Number copied.'),
              if (detail('network').isNotEmpty) Text('Network: ${detail('network')}'),
              if (detail('mobileName').isNotEmpty) Text('Name: ${detail('mobileName')}'),
              const Text('Check the name your network shows before you confirm. Never share your PIN.'),
            ] else if (detail('accountNumber').isEmpty)
              const Text('Bank payment is not set up yet. Please use mobile money.')
            else ...[
              Text('1. Pay K${products[kind]!.$2} into this account:',
                  style: Theme.of(context).textTheme.titleMedium),
              Text('Bank: ${detail('bank')}'),
              Text('Account name: ${detail('accountName')}'),
              copyable(detail('accountNumber'), 'Account number copied.'),
              if (detail('branch').isNotEmpty) Text('Branch: ${detail('branch')}'),
              const Text('Write your name as the payment reference. Never share your PIN or password.'),
            ],
            gap,
            const Text('2. After paying, type the transaction ID or bank reference:'),
            const SizedBox(height: 8),
            field(txn, 'Transaction ID or reference', max: 40),
            FilledButton(onPressed: busy ? null : send, child: const Text('I have paid')),
            gap,
            const Text('It is switched on after we see the money. This is done by hand, so it can take some '
                'hours. If it is not switched on, we return your money.'),
          ],
        ]),
      );
}
