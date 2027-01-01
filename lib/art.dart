import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

const brandGreen = Color(0xFF00875A);
const brandOrange = Color(0xFFFF7A1A);
const brandBlue = Color(0xFF1565C0);
const cream = Color(0xFFFFF9F0);

const _agent = {'User-Agent': 'ZEDSTAY/1.0 (https://github.com/oswardmalama653-ai/zed-stay-flutter)'};

/// Photos on Wikimedia Commons. Author and licence are read from Commons itself.
const photoLusaka = 'Lusaka, capital city of Zambia.jpg';
const photoDowntown = 'Downtown Lusaka.JPG';
const photoCbu = 'ZM-Copperbelt-University.JPG';
const photoHostel = 'Mulungushi University hostel.jpg';
const photoKitwe = 'Kitwe cityscape2 - Flickr.jpg';
const photoLivingstone = 'Livingstone.Zambia.jpg';

class Shot {
  final String url, credit;
  const Shot(this.url, this.credit);
}

final _cache = <String, Future<Shot?>>{};

Future<Shot?> loadShot(String file) => _cache[file] ??= _fetch(file).then((s) {
      if (s == null) _cache.remove(file); // try again next time
      return s;
    });

Future<Shot?> _fetch(String file) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
      'action': 'query',
      'format': 'json',
      'titles': 'File:$file',
      'prop': 'imageinfo',
      'iiprop': 'url|extmetadata',
      'iiurlwidth': '960',
    });
    final req = await client.getUrl(uri);
    req.headers.set('User-Agent', _agent['User-Agent']!);
    final res = await req.close().timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) return null;
    final body = jsonDecode(await res.transform(utf8.decoder).join()) as Map<String, dynamic>;
    final page = (body['query']['pages'] as Map).values.first as Map;
    final info = (page['imageinfo'] as List).first as Map;
    final meta = (info['extmetadata'] ?? {}) as Map;
    String text(String k) => '${(meta[k] as Map?)?['value'] ?? ''}'.replaceAll(RegExp(r'<[^>]*>'), '').trim();
    final licence = text('LicenseShortName');
    if (licence.isEmpty) return null;
    final author = text('Artist').isEmpty ? 'Unknown author' : text('Artist');
    return Shot(info['thumburl'] as String, '$author · $licence · Wikimedia Commons');
  } catch (_) {
    return null;
  } finally {
    client.close();
  }
}

/// A photo with a colourful drawing underneath, shown while loading or offline.
class Picture extends StatelessWidget {
  final String file;
  final int look;
  final Widget? child;
  const Picture({super.key, required this.file, this.look = 0, this.child});

  @override
  Widget build(BuildContext context) => FutureBuilder<Shot?>(
        future: loadShot(file),
        builder: (context, snap) {
          final shot = snap.data;
          return Stack(fit: StackFit.expand, children: [
            CustomPaint(painter: CampusArt(look)),
            if (shot != null)
              Image.network(shot.url,
                  fit: BoxFit.cover, headers: _agent, errorBuilder: (_, __, ___) => const SizedBox()),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x11000000), Color(0xCC000000)]),
              ),
            ),
            if (child != null) child!,
            if (shot != null)
              Positioned(
                right: 6,
                top: 4,
                left: 60,
                child: Text(shot.credit,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 9, shadows: [Shadow(blurRadius: 3)])),
              ),
          ]);
        },
      );
}

/// Original drawing: sky, sun, hills, a university hall, hostels and trees.
class CampusArt extends CustomPainter {
  final int look;
  CampusArt(this.look);

  static const skies = [
    [Color(0xFF2E9BFF), Color(0xFFFFD08A)],
    [Color(0xFFFF6F61), Color(0xFFFFC371)],
    [Color(0xFF7B61FF), Color(0xFF6FD6FF)],
    [Color(0xFF00A6A6), Color(0xFFBFF3C9)],
  ];

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final p = Paint();
    p.shader = LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: skies[look % skies.length])
        .createShader(Offset.zero & s);
    canvas.drawRect(Offset.zero & s, p);
    p.shader = null;
    void box(double x, double y, double bw, double bh, Color c) {
      p.color = c;
      canvas.drawRect(Rect.fromLTWH(x * w, y * h, bw * w, bh * h), p);
    }

    p.color = const Color(0xFFFFE45C);
    canvas.drawCircle(Offset(w * .82, h * .2), h * .09, p);
    p.color = const Color(0xFF35B36B);
    canvas.drawOval(Rect.fromLTWH(-w * .2, h * .55, w * .9, h * .5), p);
    canvas.drawOval(Rect.fromLTWH(w * .45, h * .6, w * .9, h * .5), p);

    // side hostels
    for (final x in [.04, .74]) {
      box(x, .5, .22, .28, x < .5 ? const Color(0xFFE8604C) : const Color(0xFF3F7FE0));
      for (var r = 0; r < 3; r++) {
        for (var c = 0; c < 4; c++) {
          box(x + .02 + c * .05, .53 + r * .075, .03, .04, const Color(0xFFFFF1B8));
        }
      }
    }
    // main hall
    box(.28, .46, .44, .32, const Color(0xFFFFF6E4));
    p.color = const Color(0xFFD9482B);
    canvas.drawPath(
        Path()
          ..moveTo(w * .25, h * .46)
          ..lineTo(w * .5, h * .3)
          ..lineTo(w * .75, h * .46)
          ..close(),
        p);
    for (var i = 0; i < 6; i++) {
      box(.31 + i * .07, .5, .025, .24, const Color(0xFFE3C89A));
    }
    box(.46, .62, .08, .16, const Color(0xFF6B3F2A));
    box(.26, .77, .48, .025, const Color(0xFFC9B28A));
    // ground, path and trees
    box(0, .79, 1, .21, const Color(0xFF1F8A4C));
    p.color = const Color(0xFFF2D7A6);
    canvas.drawPath(
        Path()
          ..moveTo(w * .46, h * .79)
          ..lineTo(w * .54, h * .79)
          ..lineTo(w * .68, h)
          ..lineTo(w * .32, h)
          ..close(),
        p);
    for (final x in [.015, .27, .73, .985]) {
      box(x - .006, .7, .012, .11, const Color(0xFF6B3F2A));
      p.color = const Color(0xFF8E5BD0); // jacaranda
      canvas.drawCircle(Offset(w * x, h * .68), h * .065, p);
    }
  }

  @override
  bool shouldRepaint(CampusArt old) => old.look != look;
}
