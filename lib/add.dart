import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'data.dart';
import 'home.dart';
import 'main.dart';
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

  Future<void> pickPhotos() => guard(() async {
        // photos are stored inside the listing on the free plan, so keep them small
        final files = await ImagePicker().pickMultiImage(maxWidth: 640, maxHeight: 640, imageQuality: 60);
        final out = <String>[];
        for (final f in files.take(3)) {
          out.add('data:image/jpeg;base64,${base64Encode(await f.readAsBytes())}');
        }
        if (out.fold<int>(0, (s, p) => s + p.length) > 700000) return say('Those photos are too large.');
        if (mounted) setState(() => photos = out);
      });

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
    setState(() => busy = true);
    await guard(() async {
      await FirebaseFirestore.instance.collection('listings').add({
        'name': name.text.trim(),
        'kind': kind,
        'owner': widget.me['id'],
        'owner_name': widget.me['name'],
        'phone': widget.me['phone'],
        'uni': uni,
        'town': town,
        'country': country,
        'area': area.text.trim(),
        'price': p,
        'per': per,
        'whatsapp': w,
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
        'photos': photos,
        'approved': false,
        'created': DateTime.now().millisecondsSinceEpoch,
      });
      for (final c in [name, area, price, rooms, details, walk, video, pin]) {
        c.clear();
      }
      photos = [];
      say('Uploaded. It will show to others after approval.');
      await widget.onSaved();
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final map = towns[country] ?? {};
    final unis = (map[town] ?? map.values.expand((v) => v).toList()).toSet().toList()..sort();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Landlord membership: ${feeText(country)}'),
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
      field(price, 'Rent (${countries[country]!.currency})', type: TextInputType.number),
      picker('Per', per, const {'month': 'month', 'night': 'night', 'term': 'term'},
          (v) => setState(() => per = v)),
      if (!unlimited) field(rooms, 'Empty rooms', type: TextInputType.number),
      SwitchListTile(
          title: const Text('Unlimited rooms'), value: unlimited, onChanged: (v) => setState(() => unlimited = v)),
      field(details, 'Description', max: 300),
      picker('Who it is for', gender, const {'': 'Anyone', 'Female': 'Female', 'Male': 'Male'},
          (v) => setState(() => gender = v)),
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
      field(video, 'Video link (https://)', type: TextInputType.url),
      field(pin, 'Map pin: latitude, longitude', hint: '-12.80, 28.21'),
      OutlinedButton.icon(
          onPressed: pickPhotos,
          icon: const Icon(Icons.photo),
          label: Text(photos.isEmpty ? 'Add room photos (up to 3)' : '${photos.length} photos chosen')),
      gap,
      FilledButton(onPressed: busy ? null : save, child: const Text('Upload property')),
    ]);
  }
}
