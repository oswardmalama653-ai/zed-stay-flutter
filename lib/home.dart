import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'add.dart';
import 'art.dart';
import 'back.dart';
import 'credits.dart';
import 'landing.dart';
import 'landlord.dart';
import 'listing_card.dart';
import 'approve.dart';
import 'main.dart';
import 'money.dart';
import 'photos.dart';
import 'pay.dart';
import 'privacy.dart';
import 'requests.dart';
import 'search.dart';
import 'smart.dart';
import 'trust.dart';
import 'widgets.dart';

typedef Me = Map<String, dynamic>;

class HomeScreen extends StatefulWidget {
  final Me me;
  final Future<void> Function() onSignOut, onDeleted;
  const HomeScreen({super.key, required this.me, required this.onSignOut, required this.onDeleted});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0, page = 40, searches = 0;
  Wish? wish;
  bool more = false, admin = false;
  List<Me> rows = [];
  Set<String> saved = {};
  final trail = <int>[]; // the tabs visited before this one

  /// Changes tab and remembers where the person was, for the back button.
  void show(int i) {
    if (i == tab) return;
    trail.add(tab);
    tab = i;
  }

  bool goBack() {
    if (trail.isEmpty) return false;
    setState(() => tab = trail.removeLast());
    return true;
  }

  bool get landlord => widget.me['role'] == 'landlord';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => saved = (p.getStringList('saved') ?? []).toSet());
    });
    load();
    checkAdmin();
  }

  /// The owner of ZED STAY has a record in "admins" and may change where money goes.
  Future<void> checkAdmin() async {
    try {
      final d = await FirebaseFirestore.instance.collection('admins').doc('${widget.me['id']}').get();
      if (d.exists && mounted) setState(() => admin = true);
    } catch (_) {
      // not the owner, or offline
    }
  }

  Future<void> load() => guard(() async {
        final c = FirebaseFirestore.instance.collection('listings');
        var q = c.where('approved', isEqualTo: true);
        if (widget.me['role'] != 'student') q = q.where('vis', arrayContains: 'public');
        // Landlords only load their own places: they have no search screen.
        final a = landlord ? null : await q.orderBy('created', descending: true).limit(page).get();
        final b = await c.where('owner', isEqualTo: widget.me['id']).get();
        final all = <String, Me>{
          for (final d in [...?a?.docs, ...b.docs]) d.id: {...d.data(), 'id': d.id}
        };
        final list = all.values.toList()
          ..sort((x, y) => ((y['created'] ?? 0) as num).compareTo((x['created'] ?? 0) as num));
        if (mounted) {
          setState(() {
            rows = list;
            more = (a?.docs.length ?? 0) >= page;
          });
        }
      });

  Future<void> toggleSaved(String id) async {
    setState(() => saved.contains(id) ? saved.remove(id) : saved.add(id));
    final p = await SharedPreferences.getInstance();
    await p.setStringList('saved', saved.toList());
  }

  Future<void> deleteAccount() async {
    final pw = await ask(context, 'Type your password to delete your account for good', secret: true);
    if (pw == null || pw.isEmpty) return;
    await guard(() async {
      final user = FirebaseAuth.instance.currentUser!;
      await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: user.email!, password: pw));
      final db = FirebaseFirestore.instance;
      for (final n in ['contacts', 'listings', 'requests', 'visits', 'reviews', 'seen', 'opened']) {
        final s = await db.collection(n).where('owner', isEqualTo: user.uid).get();
        for (final d in s.docs) {
          if (n == 'listings') {
            await deleteListingAndPhotos(d.reference);
          } else {
            await d.reference.delete();
          }
        }
      }
      await db.collection('profiles').doc(user.uid).delete();
      await user.delete();
      say('Your account was deleted.');
      await widget.onDeleted();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      if (landlord) ...[
        LandlordHome(
            name: '${widget.me['name']}',
            mine: [...rows.where((l) => l['owner'] == widget.me['id'])],
            onAdd: () => setState(() => show(1)),
            onRefresh: load,
            verification: VerifyCard(me: widget.me, hasListing: rows.any((l) => l['owner'] == widget.me['id'])),
            card: (l) => ListingCard(
                key: ValueKey(l['id']), listing: l, me: widget.me, own: true, onChanged: load)),
        ListView(padding: const EdgeInsets.all(12), children: [
          AddListing(
              me: widget.me,
              onSaved: () async {
                await load();
                if (mounted) {
                  setState(() {
                    trail.clear(); // do not go back to the form that was just sent
                    tab = 0;
                  });
                }
              }),
        ]),
      ] else ...[
      Landing(
          name: '${widget.me['name']}',
          student: widget.me['role'] == 'student',
          country: '${widget.me['country']}',
          rows: rows,
          onSearch: (w) => setState(() {
                wish = w;
                searches++;
                show(1);
              })),
      SearchPage(
        key: ValueKey(searches),
        wish: wish,
        me: widget.me,
        rows: rows,
        saved: saved,
        onRefresh: load,
        onSave: toggleSaved,
        onMore: more
            ? () {
                page += 40;
                load();
              }
            : null,
      ),
      ],
      RequestsPage(me: widget.me),
    ];
    final index = tab < pages.length ? tab : 0;
    return BackGuard(
        back: goBack,
        child: Scaffold(
      appBar: AppBar(title: const Text('ZED STAY'), actions: [
        PopupMenuButton<String>(
          onSelected: (v) {
            if (v == 'receipts') {
              Navigator.push(context, MaterialPageRoute(builder: (_) => PaymentsScreen(me: widget.me)));
            } else if (v == 'verify') {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const VerifyLandlords()));
            } else if (v == 'approve') {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ApproveScreen()));
            } else if (v == 'money') {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const MoneyScreen()));
            } else if (v == 'pay') {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => PayScreen(
                          me: widget.me,
                          kinds: landlord ? const ['listing', 'business', 'featured'] : const ['pass', 'visit'])));
            } else if (v == 'help') {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpScreen()));
            } else if (v == 'credits') {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CreditsScreen()));
            } else if (v == 'privacy') {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyScreen()));
            } else if (v == 'out') {
              widget.onSignOut();
            } else {
              deleteAccount();
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(enabled: false, child: Text('${widget.me['name']}')),
            const PopupMenuItem(value: 'privacy', child: Text('Privacy and safety')),
            if (admin) const PopupMenuItem(value: 'approve', child: Text('Approve payments (owner)')),
            if (admin) const PopupMenuItem(value: 'verify', child: Text('Verify landlords (owner)')),
            if (admin) const PopupMenuItem(value: 'money', child: Text('Money settings (owner)')),
            const PopupMenuItem(value: 'pay', child: Text('Prices and payment')),
            const PopupMenuItem(value: 'receipts', child: Text('My payments and receipts')),
            const PopupMenuItem(value: 'help', child: Text('Help and questions')),
            const PopupMenuItem(value: 'credits', child: Text('Photo credits')),
            const PopupMenuItem(value: 'out', child: Text('Sign out')),
            const PopupMenuItem(value: 'delete', child: Text('Delete my account')),
          ],
        ),
      ]),
      // The two home pages have their own pictures.
      body: index == 0
          ? pages[0]
          : Picture(
              key: ValueKey(index),
              file: const [photoDowntown, photoLivingstone, photoKitwe][(index - 1) % 3],
              look: index,
              light: true,
              child: pages[index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => show(i)),
        destinations: [
          if (landlord) ...const [
            NavigationDestination(icon: Icon(Icons.apartment), label: 'My places'),
            NavigationDestination(icon: Icon(Icons.add_home), label: 'Add property'),
          ] else ...const [
            NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.search), label: 'Find'),
          ],
          NavigationDestination(
              icon: const Icon(Icons.people), label: landlord ? 'People looking' : 'I need a room'),
        ],
      ),
    ));
  }
}
