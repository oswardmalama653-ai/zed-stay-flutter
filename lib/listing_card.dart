import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'contact.dart';
import 'data.dart';
import 'home.dart';
import 'main.dart';
import 'photos.dart';
import 'smart.dart';
import 'trust.dart';
import 'visit.dart';
import 'widgets.dart';

class ListingCard extends StatelessWidget {
  final Me listing, me;
  final bool own, saved;
  final VoidCallback? onSave, onCompare;
  final bool comparing;
  final Future<void> Function() onChanged;
  const ListingCard(
      {super.key,
      required this.listing,
      required this.me,
      required this.onChanged,
      this.own = false,
      this.saved = false,
      this.onSave,
      this.onCompare,
      this.comparing = false});

  List<Uint8List> photos() {
    final out = <Uint8List>[];
    for (final p in (listing['photos'] ?? []) as List) {
      if (p is String && p.startsWith('data:image/jpeg;base64,')) {
        try {
          out.add(base64Decode(p.substring(p.indexOf(',') + 1)));
        } on FormatException {
          // skip a damaged photo
        }
      }
    }
    return out;
  }

  DocumentReference<Map<String, dynamic>> get ref =>
      FirebaseFirestore.instance.collection('listings').doc(listing['id'] as String);

  Future<void> change(BuildContext context, String key, String title) async {
    final v = await ask(context, title, initial: '${listing[key] ?? ''}', type: TextInputType.number);
    final n = int.tryParse(v ?? '');
    if (v == null) return;
    if (n == null || n < 0 || (key == 'price' && n == 0)) return say('Enter a valid number.');
    await guard(() async {
      await ref.update({key: n, if (key == 'rooms') 'unlimited': false});
      await onChanged();
      say('Updated.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = listing;
    if (!own) recordOnce('seen', l, me);
    final cn = countries.containsKey(l['country']) ? l['country'] as String : 'Zambia';
    final pics = photos();
    final text = Theme.of(context).textTheme;
    final where = l['lat'] != null
        ? '${l['lat']},${l['lng']}'
        : [l['area'], l['town'], cn].where((x) => x != null && x != '').join(', ');
    final video = '${l['video_url'] ?? ''}';
    final rooms = roomsLabel(l);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (pics.isNotEmpty)
          SizedBox(
            height: 200,
            child: PageView(children: [for (final p in pics) Image.memory(p, fit: BoxFit.cover)]),
          ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (own) Chip(label: Text(l['approved'] == true ? 'Approved' : 'Waiting for approval')),
            if (l['featured'] == true || l['checked'] == true)
              Wrap(spacing: 6, children: [
                if (l['featured'] == true)
                  const Chip(
                      avatar: Icon(Icons.star, color: Colors.orange, size: 18), label: Text('Featured')),
                if (l['checked'] == true)
                  const Chip(
                      avatar: Icon(Icons.verified, color: Colors.green, size: 18),
                      label: Text('Checked by ZED STAY')),
              ]),
            if (l['owner'] != null) VerifiedBadge(owner: '${l['owner']}'),
            Text('${l['name']}', style: text.titleLarge),
            Text('${money(l['price'] as num, cn)} / ${l['per']}', style: text.titleMedium),
            Text([l['kind'], l['area'], l['town']].where((x) => x != null && x != '').join(' · ')),
            Text('${l['details'] ?? ''}'),
            Wrap(spacing: 6, children: [
              for (final x in [
                if (l['gender'] != null && l['gender'] != '') '${l['gender']} only',
                if (rooms.isNotEmpty) rooms,
                if (l['walk'] != null) '${l['walk']} min walk',
                ...((l['amen'] ?? []) as List).map((a) => '$a'),
              ])
                Chip(label: Text(x), visualDensity: VisualDensity.compact),
            ]),
            if (own) StatsLine(listing: l),
            Wrap(spacing: 8, children: [
              if (!own) ContactBar(listing: l, me: me),
              if (!own && onCompare != null)
                FilterChip(label: const Text('Compare'), selected: comparing, onSelected: (_) => onCompare!()),
              OutlinedButton(
                  onPressed: () => open(
                      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(where)}'),
                  child: const Text('Map')),
              if (video.startsWith('https://'))
                OutlinedButton(onPressed: () => open(video), child: const Text('Video')),
              if (!own && me['role'] != 'landlord')
                FilledButton.tonalIcon(
                    icon: const Icon(Icons.directions_walk, size: 18),
                    label: const Text('Visit for me: K$visitFee'),
                    onPressed: () => askVisit(context, l, me)),
              if (own || pics.isNotEmpty)
                OutlinedButton.icon(
                    icon: const Icon(Icons.photo_library, size: 18),
                    label: Text(own ? 'Add photos' : 'All photos'),
                    onPressed: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => PhotosScreen(listing: l, own: own)))),
              OutlinedButton.icon(
                  icon: const Icon(Icons.rate_review, size: 18),
                  label: const Text('Reviews'),
                  onPressed: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => ReviewsScreen(listing: l, me: me)))),
              OutlinedButton.icon(
                  icon: const Icon(Icons.share, size: 18),
                  label: const Text('Share'),
                  onPressed: () => open('https://wa.me/?text=${Uri.encodeComponent(shareText(l, cn))}')),
              if (!own && onSave != null)
                IconButton(onPressed: onSave, icon: Icon(saved ? Icons.star : Icons.star_border)),
              if (!own)
                TextButton(
                    onPressed: () async {
                      final why = await ask(context, 'What is wrong with this listing?');
                      if (why == null || why.isEmpty) return;
                      await guard(() async {
                        await FirebaseFirestore.instance.collection('reports').add({
                          'listing': l['id'],
                          'by': me['id'],
                          'reason': why.length > 200 ? why.substring(0, 200) : why,
                          'created': DateTime.now().millisecondsSinceEpoch,
                        });
                        say('Report sent. Thank you.');
                      });
                    },
                    child: const Text('Report')),
              if (own) ...[
                OutlinedButton(
                    onPressed: () => change(context, 'rooms', 'Empty rooms'), child: const Text('Rooms')),
                OutlinedButton(
                    onPressed: () => change(context, 'price', 'New price'), child: const Text('Price')),
                TextButton(
                    onPressed: () async {
                      final ok = await ask(context, 'Type DELETE to remove this property');
                      if (ok?.toUpperCase() != 'DELETE') return;
                      await guard(() async {
                        await deleteListingAndPhotos(ref);
                        await onChanged();
                      });
                    },
                    child: const Text('Delete')),
              ],
            ]),
          ]),
        ),
      ]),
    );
  }
}

/// The message a person sends to friends. It carries the app link, so each share invites someone.
String shareText(Me l, String country) {
  final place = [l['area'], l['town']].where((x) => x != null && x != '').join(', ');
  return '${l['name']} in $place: ${money(l['price'] as num, country)} / ${l['per']}. '
      'Seen on ZED STAY. Get the app: '
      'https://github.com/oswardmalama653-ai/zed-stay-flutter/releases/latest/download/zed-stay-arm64.apk';
}
