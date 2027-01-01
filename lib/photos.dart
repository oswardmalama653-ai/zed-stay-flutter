import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'main.dart';

/// Shrinks a chosen picture to text small enough to store.
Future<String> photoText(XFile f) async => 'data:image/jpeg;base64,${base64Encode(await f.readAsBytes())}';

Future<List<XFile>> choosePhotos() => ImagePicker().pickMultiImage(maxWidth: 640, maxHeight: 640, imageQuality: 60);

Future<XFile?> snapPhoto() =>
    ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 640, maxHeight: 640, imageQuality: 60);

Image photoImage(String data, {BoxFit fit = BoxFit.cover, double? width, double? height}) =>
    Image.memory(base64Decode(data.substring(data.indexOf(',') + 1)),
        fit: fit,
        width: width,
        height: height,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image));

/// All photos of one property. The owner can add and remove them.
class PhotosScreen extends StatefulWidget {
  final Map<String, dynamic> listing;
  final bool own;
  const PhotosScreen({super.key, required this.listing, required this.own});
  @override
  State<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends State<PhotosScreen> {
  List<QueryDocumentSnapshot<Map<String, dynamic>>> more = [];
  bool loading = true;
  String progress = '';

  CollectionReference<Map<String, dynamic>> get store => FirebaseFirestore.instance
      .collection('listings')
      .doc(widget.listing['id'] as String)
      .collection('photos');

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    await guard(() async {
      more = (await store.orderBy('n').get()).docs;
    });
    if (mounted) setState(() => loading = false);
  }

  Future<void> add(Future<List<XFile>> Function() pick) async {
    await guard(() async {
      final files = await pick();
      final owner = widget.listing['owner'];
      var i = 0;
      for (final f in files) {
        i++;
        if (mounted) setState(() => progress = 'Uploading photo $i of ${files.length}');
        await store.add(
            {'owner': owner, 'data': await photoText(f), 'n': DateTime.now().millisecondsSinceEpoch});
      }
    });
    if (mounted) setState(() => progress = '');
    await load();
  }

  @override
  Widget build(BuildContext context) {
    final covers = [for (final p in (widget.listing['photos'] ?? []) as List) '$p'];
    final all = [
      for (final p in covers) (p, null),
      for (final d in more) ('${d.data()['data']}', d.reference),
    ];
    return Scaffold(
      appBar: AppBar(title: Text('Photos: ${widget.listing['name']}')),
      body: Column(children: [
        if (widget.own)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(
                  onPressed: progress.isEmpty ? () => add(choosePhotos) : null,
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Add from gallery')),
              OutlinedButton.icon(
                  onPressed: progress.isEmpty
                      ? () => add(() async {
                            final f = await snapPhoto();
                            return [if (f != null) f];
                          })
                      : null,
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Take a photo')),
            ]),
          ),
        if (progress.isNotEmpty) Text(progress),
        if (loading) const LinearProgressIndicator(),
        Expanded(
          child: all.isEmpty && !loading
              ? const Center(child: Text('No photos yet.'))
              : GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 220, mainAxisSpacing: 8, crossAxisSpacing: 8),
                  itemCount: all.length,
                  itemBuilder: (_, i) {
                    final (data, ref) = all[i];
                    return Stack(fit: StackFit.expand, children: [
                      GestureDetector(
                        onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => Dialog(
                                child: InteractiveViewer(child: photoImage(data, fit: BoxFit.contain)))),
                        child: ClipRRect(borderRadius: BorderRadius.circular(12), child: photoImage(data)),
                      ),
                      if (widget.own && ref != null)
                        Positioned(
                          right: 0,
                          child: IconButton.filled(
                              tooltip: 'Remove photo',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => guard(() async {
                                    await ref.delete();
                                    await load();
                                  }),
                              icon: const Icon(Icons.close)),
                        ),
                    ]);
                  }),
        ),
      ]),
    );
  }
}

/// A listing's extra photos are stored under it, so remove them before the listing.
Future<void> deleteListingAndPhotos(DocumentReference<Map<String, dynamic>> listing) async {
  final photos = await listing.collection('photos').get();
  for (final d in photos.docs) {
    await d.reference.delete();
  }
  await listing.delete();
}
