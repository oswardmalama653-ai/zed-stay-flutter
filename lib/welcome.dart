import 'dart:async';

import 'package:flutter/material.dart';

import 'art.dart';
import 'credits.dart';
import 'pay.dart';

const _slides = [
  (photoUnza, 'Find your room near campus', 'Boarding houses, apartments and lodges in Zambia.'),
  (photoCbu, 'Reach the landlord', '3 contacts free, then K30 a month.'),
  (photoHostel, 'Own a place? Be seen', 'List your rooms and reach students.'),
];

class WelcomeScreen extends StatefulWidget {
  final void Function(bool signIn) onStart;
  const WelcomeScreen({super.key, required this.onStart});
  @override
  State<WelcomeScreen> createState() => _WelcomeState();
}

class _WelcomeState extends State<WelcomeScreen> {
  final pages = PageController();
  int at = 0;
  late final Timer timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (pages.hasClients) {
        pages.animateToPage((at + 1) % _slides.length,
            duration: const Duration(milliseconds: 600), curve: Curves.easeInOut);
      }
    });
  }

  @override
  void dispose() {
    timer.cancel();
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(children: [
          PageView.builder(
            controller: pages,
            itemCount: _slides.length,
            onPageChanged: (i) => setState(() => at = i),
            itemBuilder: (_, i) => Picture(
              file: _slides[i].$1,
              look: i,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 290),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_slides[i].$2,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 32, height: 1.15, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 8),
                      Text(_slides[i].$3, style: const TextStyle(color: Colors.white, fontSize: 16)),
                    ]),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('🏠 ZED STAY',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        shadows: [Shadow(blurRadius: 6)])),
                const Spacer(),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.all(4),
                        width: i == at ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                            color: i == at ? brandOrange : Colors.white70,
                            borderRadius: BorderRadius.circular(8))),
                ]),
                const SizedBox(height: 14),
                FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: brandOrange, padding: const EdgeInsets.all(16)),
                    onPressed: () => widget.onStart(false),
                    child: const Text('Get started', style: TextStyle(fontSize: 17))),
                const SizedBox(height: 8),
                OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white),
                        padding: const EdgeInsets.all(14)),
                    onPressed: () => widget.onStart(true),
                    child: const Text('I already have an account')),
                TextButton(
                    style: TextButton.styleFrom(
                        foregroundColor: Colors.white70, visualDensity: VisualDensity.compact),
                    onPressed: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const CreditsScreen())),
                    child: const Text('Photo credits', style: TextStyle(fontSize: 12))),
                TextButton(
                    style: TextButton.styleFrom(
                        foregroundColor: Colors.white, visualDensity: VisualDensity.compact),
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                const PayScreen(kinds: ['pass', 'visit', 'listing', 'business', 'featured']))),
                    child: const Text('See prices')),
              ]),
            ),
          ),
        ]),
      );
}
