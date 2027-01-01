import 'package:flutter/material.dart';

import 'art.dart';
import 'places.dart';

class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final files = <String>{
      ...shownPhotos,
      for (final c in campusPhotos.values) ...c,
      for (final c in cityPhotos.values) ...c.values,
    }.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Photo credits')),
      body: ListView.builder(
        itemCount: files.length + 1,
        itemBuilder: (_, i) {
          if (i == 0) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Photos come from Wikimedia Commons. They are resized and cropped. '
                  'Thank you to the photographers. Licence texts: creativecommons.org/licenses'),
            );
          }
          final file = files[i - 1];
          return FutureBuilder<Shot?>(
            future: loadShot(file, 330),
            builder: (_, s) => ListTile(
              dense: true,
              title: Text(file.replaceAll('_', ' ')),
              subtitle: Text(s.data?.credit ?? 'See commons.wikimedia.org/wiki/File:$file'),
            ),
          );
        },
      ),
    );
  }
}
