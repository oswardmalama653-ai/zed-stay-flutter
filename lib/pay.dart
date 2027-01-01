import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'home.dart';
import 'main.dart';
import 'widgets.dart';

const payNumber = '0776460791';
const passFee = 30, listingFee = 100, featuredFee = 50, businessFee = 250;
const freeContacts = 3;

/// kind -> (what is bought, kwacha)
const products = <String, (String, int)>{
  'pass': ('Pass: unlimited landlord contacts, 1 month', passFee),
  'listing': ('Property listing, 1 month', listingFee),
  'business': ('Hotel or lodge membership, 1 month', businessFee),
  'featured': ('Featured listing, 1 week', featuredFee),
  'visit': ('Visit for me, after we agree a day', 100),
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
  bool busy = false;

  Future<void> send() async {
    final id = txn.text.trim();
    if (id.length < 6) return say('Type the transaction ID from your mobile money message.');
    setState(() => busy = true);
    await guard(() async {
      await FirebaseFirestore.instance.collection('payments').add({
        'owner': widget.me!['id'],
        'kind': kind,
        'amount': products[kind]!.$2,
        'txn': id,
        'name': '${widget.me!['name']}',
        'whatsapp': '${widget.me!['whatsapp']}',
        'created': DateTime.now().millisecondsSinceEpoch,
      });
      txn.clear();
      say('Thank you. We check the payment and then switch it on.');
    });
    if (mounted) setState(() => busy = false);
  }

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
          if (widget.me != null) ...[
            gap,
            Text('1. Send K${products[kind]!.$2} by mobile money to:',
                style: Theme.of(context).textTheme.titleMedium),
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
              const SelectableText(payNumber,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
              IconButton(
                  tooltip: 'Copy number',
                  icon: const Icon(Icons.copy),
                  onPressed: () async {
                    await Clipboard.setData(const ClipboardData(text: payNumber));
                    say('Number copied.');
                  }),
            ]),
            const Text('Check the name your network shows before you confirm. Never share your PIN.'),
            gap,
            const Text('2. Type the transaction ID from the message you receive:'),
            const SizedBox(height: 8),
            field(txn, 'Transaction ID', max: 40),
            FilledButton(onPressed: busy ? null : send, child: const Text('I have paid')),
            gap,
            const Text('It is switched on after we see the money. This is done by hand, so it can take some '
                'hours. If it is not switched on, we return your money.'),
          ],
        ]),
      );
}
