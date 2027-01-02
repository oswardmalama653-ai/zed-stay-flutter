import 'package:flutter/material.dart';

const _parts = [
  (
    'What we keep',
    'Your name, account type, country, town or university, phone, WhatsApp and email. If you list a property: '
        'its details and photos. If you ask for a room: your first name, WhatsApp number and request. '
        'If you report a listing: your report. If you ask for a visit: your name, WhatsApp number and note, seen only by ZED STAY. If you pay: your name, WhatsApp number, how you paid and the transaction reference. '
        'We also note which listings you saw and which numbers you opened; landlords see only the totals in the app. '
        'If you write a review: your first name, stars and words, which signed-in users can read.'
  ),
  (
    'Who can see it',
    'Signed-in users can see approved listings. Landlord numbers are shown after a free unlock or with a Pass. Room requests are '
        'shown only to landlords that ZED STAY has verified.'
        ' For landlord verification you send photos and a location pin on WhatsApp. We delete the photos after checking.'
  ),
  (
    'Where it is kept',
    'In Google Firebase. Pictures of towns and campuses are downloaded from Wikimedia Commons, whose servers '
        'see your internet address. Saved places stay on your phone.'
  ),
  (
    'Deleting your data',
    'Use "Delete my account" in the menu. It removes your profile, your listings, your room requests, visit requests, reviews and viewing records. '
        'Reports, payment records and your list of unlocked contacts are kept.'
  ),
  (
    'Contact us',
    'oswardmalama653@gmail.com'
  ),
  (
    'Stay safe',
    'Never pay a deposit before you have seen the room and met the owner. A "Checked by ZED STAY" badge means '
        'we looked at the listing; it is not a guarantee. Report anything that looks wrong.'
  ),
];

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Privacy and safety')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          for (final (title, body) in _parts) ...[
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(body),
            const SizedBox(height: 16),
          ],
        ]),
      );
}
