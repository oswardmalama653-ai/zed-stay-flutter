import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'art.dart';
import 'data.dart';
import 'main.dart';
import 'widgets.dart';

class AuthScreen extends StatefulWidget {
  final Future<void> Function() onDone;
  final bool startSignIn;
  const AuthScreen({super.key, required this.onDone, this.startSignIn = false});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final name = TextEditingController(), phone = TextEditingController(), wa = TextEditingController();
  final email = TextEditingController(), password = TextEditingController();
  String country = 'Zambia', role = 'student', home = '';
  final offer = <String>{};
  late bool signIn = widget.startSignIn;
  bool busy = false;

  Future<void> run(Future<void> Function() action) async {
    setState(() => busy = true);
    await guard(action);
    if (mounted) setState(() => busy = false);
  }

  Future<void> submit() => run(() async {
        final auth = FirebaseAuth.instance;
        final mail = email.text.trim();
        if (signIn) {
          await auth.signInWithEmailAndPassword(email: mail, password: password.text);
          await widget.onDone();
          return;
        }
        final p = normalisePhone(phone.text, country);
        final w = wa.text.trim().isEmpty ? p : normalisePhone(wa.text, country);
        if (name.text.trim().isEmpty) return say('Enter your name.');
        if (p == null || w == null) {
          return say('Enter a valid number, for example ${countries[country]!.example}.');
        }
        if (role == 'landlord' && (home.isEmpty || offer.isEmpty)) {
          return say('Choose your town and at least one type of accommodation.');
        }
        if (auth.currentUser == null) {
          if (mail.isEmpty || password.text.length < 8) {
            return say('Enter your email and a password of at least 8 characters.');
          }
          await auth.createUserWithEmailAndPassword(email: mail, password: password.text);
          await auth.currentUser!.sendEmailVerification();
        }
        await FirebaseFirestore.instance.collection('profiles').doc(auth.currentUser!.uid).set({
          'name': name.text.trim(),
          'role': role,
          'country': country,
          'phone': p,
          'whatsapp': w,
          'email': auth.currentUser!.email,
          'home': home,
          'kinds': offer.toList(),
        });
        await widget.onDone();
      });

  @override
  Widget build(BuildContext context) {
    final map = towns[country] ?? {};
    final options = <String>{...map.keys, if (role == 'student') ...map.values.expand((v) => v)}.toList()
      ..sort();
    return Scaffold(
      appBar: AppBar(title: const Text('ZED STAY')),
      body: Picture(
          file: photoDowntown,
          look: 1,
          light: true,
          child: ListView(padding: const EdgeInsets.all(16), children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: const SizedBox(
            height: 150,
            child: Picture(
              file: photoCbu,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Text('Your room near campus.',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ),
        ),
        gap,
        if (!signIn) ...[
          countryPicker('My country', country, (v) => setState(() {
                country = v;
                home = '';
              })),
          picker('I am', role, roles, (v) => setState(() {
                role = v;
                home = '';
              })),
          field(name, role == 'landlord' ? 'Your name or company name' : 'Full name', max: 60),
          chooser(context, role == 'landlord' ? 'Town of your property' : 'My university or town', home,
              options, (v) => setState(() => home = v)),
          if (role == 'landlord') ...[
            const Text('What do you offer?'),
            Wrap(spacing: 8, children: [
              for (final k in kinds)
                FilterChip(
                    label: Text(k),
                    selected: offer.contains(k),
                    onSelected: (on) => setState(() => on ? offer.add(k) : offer.remove(k))),
            ]),
            Text('Listing: ${feeText(country)} a month. Hotels and lodges: K250 a month.'),
            gap,
          ],
          field(phone, 'Phone number', type: TextInputType.phone, hint: countries[country]!.example),
          field(wa, 'WhatsApp number (if different)', type: TextInputType.phone),
        ],
        field(email, 'Email', type: TextInputType.emailAddress),
        field(password, 'Password (8+ characters)', secret: true),
        FilledButton(onPressed: busy ? null : submit, child: Text(signIn ? 'Sign in' : 'Create account')),
        TextButton(
            onPressed: () => setState(() => signIn = !signIn),
            child: Text(signIn ? 'New here: create an account' : 'I have an account: sign in')),
        if (signIn)
          TextButton(
              onPressed: () => run(() async {
                    if (email.text.trim().isEmpty) return say('Type your email first.');
                    await FirebaseAuth.instance.sendPasswordResetEmail(email: email.text.trim());
                    say('If that email has an account, a reset link has been sent.');
                  }),
              child: const Text('Forgot password')),
        gap,
        const Text(
            'We store your name, phone, WhatsApp and email to run your account. You can delete your account and data at any time. Never pay a deposit before you have seen the room.'),
      ])),
    );
  }
}

class VerifyScreen extends StatelessWidget {
  final String email;
  final Future<void> Function() onCheck, onSignOut;
  const VerifyScreen({super.key, required this.email, required this.onCheck, required this.onSignOut});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Confirm your email')),
        body: Picture(
            file: photoLusaka,
            light: true,
            child: ListView(padding: const EdgeInsets.all(16), children: [
          Text('We sent a link to $email. Open it (check spam too), then press the button.'),
          gap,
          FilledButton(
              onPressed: () async {
                await onCheck();
                if (!(FirebaseAuth.instance.currentUser?.emailVerified ?? true)) {
                  say('Not confirmed yet. Open the link in your email first.');
                }
              },
              child: const Text('I have confirmed')),
          TextButton(
              onPressed: () => guard(() async {
                    await FirebaseAuth.instance.currentUser?.sendEmailVerification();
                    say('Sent again.');
                  }),
              child: const Text('Send again')),
          TextButton(onPressed: onSignOut, child: const Text('Sign out')),
        ])),
      );
}
