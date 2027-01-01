import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'data.dart';
import 'home.dart';
import 'main.dart';
import 'pay.dart';
import 'photos.dart';
import 'widgets.dart';

class AddListing extends StatefulWidget {
  final Me me;
  final Future<void> Function() onSaved;
  const AddListing({super.key, required this.me, required this.onSaved});
  @override
  State<AddListing> createState() => _AddListingState();
}

class _AddListingState extends State<AddListing> {
  final name = TextEditingController(), area = TextEditingController(), price = TextEditingController();
  final rooms = TextEditingController(), details = TextEditingController(), wa = TextEditingController();
  final walk = TextEditingController(), video = TextEditingController(), pin = TextEditingController();
  late String country, town, kind;
  String uni = '', per = 'month', gender = '';
  String progress = '';
  bool unlimited = false, students = true, public = false, busy = false;
  final amen = <String>{};
  List<String> photos = [];

  @override
  void initState() {
    super.initState();
    country = countries.containsKey(widget.me['country']) ? widget.me['country'] as String : 'Zambia';
    town = '${widget.me['home'] ?? ''}';
    final offered = List<String>.from((widget.me['kinds'] ?? []) as List);
    kind = offered.isEmpty ? kinds.first : offered.first;
    public = kind != 'Boarding house';
    wa.text = '${widget.me['whatsapp'] ?? ''}';
  }

  bool get business => kind == 'Hotel' || kind == 'Lodge';

  Widget section(IconData icon, String title) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 10),
        child: Row(children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
        ]),
      );

  /// Any number of photos. The first 3 are shown on the card.
  Future<void> addPhotos(List<XFile> files) async {
    final next = [...photos];
    for (final f in files) {
      next.add(await photoText(f));
    }
    if (mounted) setState(() => photos = next);
  }

  Future<void> takePhoto() => guard(() async {
        final f = await snapPhoto();
        if (f != null) await addPhotos([f]);
      });

  Future<void> pickPhotos() => guard(() async => addPhotos(await choosePhotos()));

  Future<void> save() async {
    final p = num.tryParse(price.text)?.round() ?? 0;
    final r = int.tryParse(rooms.text);
    final w = normalisePhone(wa.text, country);
    final link = video.text.trim();
    double? lat, lng;
    if (pin.text.trim().isNotEmpty) {
      final parts = pin.text.split(',').map((s) => double.tryParse(s.trim())).toList();
      if (parts.length != 2 || parts[0] == null || parts[1] == null) {
        return say('Write the map pin as latitude, longitude.');
      }
      lat = parts[0];
      lng = parts[1];
    }
    if (name.text.trim().isEmpty || town.isEmpty || p <= 0) {
      return say('Enter the property name, town and price.');
    }
    if (!unlimited && (r == null || r < 0)) return say('Enter the number of empty rooms.');
    if (w == null) return say('Enter a valid WhatsApp number, for example ${countries[country]!.example}.');
    if (!students && !public) return say('Choose who can see this property.');
    if (link.isNotEmpty && !link.startsWith('https://')) return say('The video link must start with https://');
    final cover = photos.take(3).toList();
    if (cover.fold<int>(0, (s, p) => s + p.length) > 700000) {
      return say('The first 3 photos are too large. Remove one and choose another.');
    }
    final extra = photos.skip(3).toList();
    setState(() => busy = true);
    await guard(() async {
      // The numbers are saved apart from the listing, so they can be locked.
      final db = FirebaseFirestore.instance;
      final ref = db.collection('listings').doc();
      final batch = db.batch();
      batch.set(ref, {
        'name': name.text.trim(),
        'kind': kind,
        'owner': widget.me['id'],
        'owner_name': widget.me['name'],
        'uni': uni,
        'town': town,
        'country': country,
        'area': area.text.trim(),
        'price': p,
        'per': per,
        'details': details.text.trim(),
        'lat': lat,
        'lng': lng,
        'gender': gender,
        'rooms': unlimited ? null : r,
        'unlimited': unlimited,
        'vis': [if (students) 'students', if (public) 'public'],
        'walk': int.tryParse(walk.text),
        'amen': amen.toList(),
        'video_url': link.isEmpty ? null : link,
        'photos': cover,
        'approved': false,
        'created': DateTime.now().millisecondsSinceEpoch,
      });
      batch.set(db.collection('contacts').doc(ref.id),
          {'owner': widget.me['id'], 'phone': widget.me['phone'], 'whatsapp': w});
      await batch.commit();
      var failed = 0;
      for (var i = 0; i < extra.length; i++) {
        if (mounted) setState(() => progress = 'Uploading photo ${i + 4} of ${photos.length}');
        try {
          await ref.collection('photos').add(
              {'owner': widget.me['id'], 'data': extra[i], 'n': DateTime.now().millisecondsSinceEpoch});
        } on FirebaseException {
          failed++;
        }
      }
      progress = '';
      for (final c in [name, area, price, rooms, details, walk, video, pin]) {
        c.clear();
      }
      photos = [];
      say(failed == 0
          ? 'Uploaded. Pay the listing fee; it shows after approval.'
          : 'Uploaded, but $failed photos failed. Add them again with the Photos button.');
      await widget.onSaved();
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final map = towns[country] ?? {};
    final unis = (map[town] ?? map.values.expand((v) => v).toList()).toSet().toList()..sort();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        color: const Color(0xFFFFF0D6),
        child: ListTile(
          leading: const Icon(Icons.payments, color: Colors.deepOrange),
          title: Text('Listing: ${feeText(country, business ? businessFee : listingFee)} a month'),
          subtitle: const Text('It goes live after payment and approval. Tap to pay.'),
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      PayScreen(me: widget.me, kinds: [business ? 'business' : 'listing', 'featured']))),
        ),
      ),
      section(Icons.apartment, 'Your property'),
      gap,
      field(name, 'Property name', max: 60),
      picker('Type', kind, {for (final k in kinds) k: k}, (v) => setState(() {
            kind = v;
            public = v != 'Boarding house';
          })),
      countryPicker('Country', country, (v) => setState(() {
            country = v;
            town = uni = '';
          })),
      chooser(context, 'Town', town, map.keys.toList()..sort(), (v) => setState(() {
            town = v;
            uni = '';
          })),
      chooser(context, 'Nearest university', uni, unis, (v) => setState(() => uni = v)),
      field(area, 'Area', max: 60),
      section(Icons.sell, 'Price and rooms'),
      field(price, 'Rent (${countries[country]!.currency})', type: TextInputType.number),
      picker('Per', per, const {'month': 'month', 'night': 'night', 'term': 'term'},
          (v) => setState(() => per = v)),
      if (!unlimited) field(rooms, 'Empty rooms', type: TextInputType.number),
      SwitchListTile(
          title: const Text('Unlimited rooms'), value: unlimited, onChanged: (v) => setState(() => unlimited = v)),
      field(details, 'Description', max: 300),
      picker('Who it is for', gender, const {'': 'Anyone', 'Female': 'Female', 'Male': 'Male'},
          (v) => setState(() => gender = v)),
      section(Icons.checklist, 'What it offers'),
      Wrap(spacing: 8, children: [
        for (final a in amenities)
          FilterChip(
              label: Text(a),
              selected: amen.contains(a),
              onSelected: (on) => setState(() => on ? amen.add(a) : amen.remove(a))),
      ]),
      CheckboxListTile(
          title: const Text('Students can see it'), value: students, onChanged: (v) => setState(() => students = v!)),
      CheckboxListTile(
          title: const Text('Everyone else can see it'), value: public, onChanged: (v) => setState(() => public = v!)),
      field(wa, 'WhatsApp number', type: TextInputType.phone),
      field(walk, 'Minutes on foot to campus', type: TextInputType.number),
      field(pin, 'Map pin: latitude, longitude', hint: '-12.80, 28.21'),
      section(Icons.photo_camera, 'Photos of rooms and buildings'),
      const Text('Add as many as you like. The first 3 show on your card; all show under "Photos".'),
      const SizedBox(height: 8),
      if (photos.isNotEmpty) ...[
        SizedBox(
          height: 96,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final p in photos)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Stack(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(base64Decode(p.substring(p.indexOf(',') + 1)),
                        width: 96, height: 96, fit: BoxFit.cover),
                  ),
                  Positioned(
                    right: 0,
                    child: IconButton.filled(
                        tooltip: 'Remove photo',
                        iconSize: 16,
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() => photos = [...photos]..remove(p)),
                        icon: const Icon(Icons.close)),
                  ),
                ]),
              ),
          ]),
        ),
        gap,
      ],
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton.icon(
            onPressed: takePhoto, icon: const Icon(Icons.photo_camera), label: const Text('Take a photo')),
        OutlinedButton.icon(
            onPressed: pickPhotos, icon: const Icon(Icons.photo_library), label: const Text('From gallery')),
      ]),
      section(Icons.videocam, 'Short video (optional)'),
      const Text('Upload your video to YouTube, TikTok or Facebook, then paste its link here.'),
      const SizedBox(height: 8),
      field(video, 'Video link, optional (https://)', type: TextInputType.url),
      gap,
      if (progress.isNotEmpty) Text(progress),
      FilledButton(onPressed: busy ? null : save, child: const Text('Upload property')),
    ]);
  }
}
