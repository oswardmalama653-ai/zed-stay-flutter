import 'package:flutter/material.dart';

import 'art.dart';
import 'home.dart';

/// The landlord's first screen: their own places, and no search tools.
class LandlordHome extends StatelessWidget {
  final String name;
  final List<Me> mine;
  final VoidCallback onAdd;
  final Future<void> Function() onRefresh;
  final Widget Function(Me) card;
  const LandlordHome(
      {super.key,
      required this.name,
      required this.mine,
      required this.onAdd,
      required this.onRefresh,
      required this.card});

  Widget stat(String number, String label, Color colour) => Expanded(
        child: Card(
          color: colour,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Column(children: [
              Text(number,
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
              FittedBox(child: Text(label, style: const TextStyle(color: Colors.white))),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final live = mine.where((l) => l['approved'] == true).length;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        SizedBox(
          height: 230,
          child: Picture(
            file: photoHostel,
            look: 1,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Welcome, ${name.trim().split(' ').first}',
                        style: const TextStyle(color: Colors.white, fontSize: 16)),
                    const Text('Advertise your place',
                        style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                        onPressed: onAdd,
                        icon: const Icon(Icons.add_a_photo),
                        label: const Text('Add a property')),
                  ]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Row(children: [
            stat('${mine.length}', 'My places', brandBlue),
            stat('$live', 'Approved', brandGreen),
            stat('${mine.length - live}', 'Waiting', brandOrange),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (mine.isEmpty)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.apartment, color: brandGreen, size: 36),
                  title: Text('No property yet'),
                  subtitle: Text('Add your boarding house, apartment, lodge or hotel with photos.'),
                ),
              ),
            for (final l in mine) card(l),
            const Card(
              child: ListTile(
                leading: Icon(Icons.verified_user, color: brandBlue, size: 36),
                title: Text('Get the "Verified landlord" badge'),
                subtitle: SelectableText(
                    'We meet you and see the property first. Ask for a check: oswardmalama653@gmail.com'),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
