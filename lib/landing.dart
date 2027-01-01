import 'package:flutter/material.dart';

import 'alert.dart';
import 'art.dart';
import 'data.dart';
import 'home.dart';
import 'main.dart';
import 'moving.dart';
import 'places.dart';
import 'widgets.dart';

/// What the person asked for on the home page.
class Wish {
  final String text, kind, uni, town, country;
  final int maxPrice;
  final bool savedOnly;
  const Wish({this.text = '', this.kind = '', this.uni = '', this.town = '', this.country = '', this.maxPrice = 0, this.savedOnly = false});
}

const _kinds = [
  ('Boarding house', Icons.home_rounded, brandGreen),
  ('Apartment', Icons.apartment, brandBlue),
  ('Lodge', Icons.cabin, brandOrange),
  ('Hotel', Icons.hotel, Color(0xFF8E24AA)),
  ('Guest house', Icons.villa, Color(0xFFD81B60)),
  ('Hostel', Icons.bed, Color(0xFF00897B)),
];

class Landing extends StatefulWidget {
  final String name, country;
  final bool student;
  final void Function(Wish) onSearch;
  final List<Me> rows;
  const Landing(
      {super.key, required this.name, required this.student, required this.onSearch, this.country = 'Zambia', this.rows = const []});
  @override
  State<Landing> createState() => _LandingState();
}

class _LandingState extends State<Landing> {
  final box = TextEditingController();
  late String country = countries.containsKey(widget.country) ? widget.country : 'Zambia';
  List<String> cities = [], campuses = [];

  @override
  void initState() {
    super.initState();
    shuffle();
  }

  /// A new random order each time the page opens or the country changes.
  void shuffle() {
    cities = (cityPhotos[country]?.keys.toList() ?? <String>[])..shuffle();
    final all = {...(towns[country] ?? {}).values.expand((v) => v)}.toList()..shuffle();
    // Zambia: campuses with checked photos lead, then the rest.
    final known = country == 'Zambia' ? (campusPhotos.keys.toList()..shuffle()) : <String>[];
    campuses = [...known, ...all.where((u) => !known.contains(u))].take(24).toList();
  }

  @override
  void dispose() {
    box.dispose();
    super.dispose();
  }

  void go() => widget.onSearch(Wish(text: box.text.trim(), country: country));

  Widget title(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
        child: Text(t, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
      );

  Widget tile(String label, int look, Wish wish, {String? file, String? article}) => GestureDetector(
        onTap: () => widget.onSearch(wish),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Picture(
            key: ValueKey(label),
            file: file,
            article: article,
            look: look,
            width: 500,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Text(label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        shadows: [Shadow(blurRadius: 4)])),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final first = widget.name.trim().split(' ').first;
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      SizedBox(
        height: 260,
        child: Picture(
          file: (cityPhotos[country] ?? cityPhotos['Zambia']!).values.first,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hello $first 👋', style: const TextStyle(color: Colors.white, fontSize: 16)),
                  const Text('What are you looking for?',
                      style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: box,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => go(),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      hintText: 'Area, town, university or name',
                      prefixIcon: const Icon(Icons.search, color: brandGreen),
                      suffixIcon: IconButton(
                          tooltip: 'Search',
                          icon: const Icon(Icons.arrow_circle_right, color: brandOrange, size: 32),
                          onPressed: go),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                    ),
                  ),
                ]),
          ),
        ),
      ),
      RoomAlert(
          rows: widget.rows,
          country: countries.containsKey(widget.country) ? widget.country : 'Zambia',
          onSearch: widget.onSearch),
      title('Choose a type of place'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Wrap(alignment: WrapAlignment.spaceBetween, runSpacing: 10, children: [
          for (final (name, icon, colour) in _kinds)
            FractionallySizedBox(
              widthFactor: 1 / 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Material(
                  color: colour,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => widget.onSearch(Wish(kind: name, country: country)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 2),
                      child: Column(children: [
                        Icon(icon, color: Colors.white, size: 30),
                        const SizedBox(height: 6),
                        FittedBox(
                            child: Text(name,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        child: countryPicker(
            'Country',
            country,
            (v) => setState(() {
                  country = v;
                  shuffle();
                })),
      ),
      if (widget.student && campuses.isNotEmpty) ...[
        title('Universities in $country'),
        MovingRow(
          key: ValueKey('u$country'),
          height: 170,
          cardWidth: 230,
          count: campuses.length,
          builder: (_, i) {
            final name = campuses[i];
            final own = campusPhotos[name];
            return tile(name, i + 1, Wish(uni: name, country: country),
                file: own == null ? null : own[i % own.length],
                // outside Zambia, use the photo from the university's Wikipedia page
                article: country == 'Zambia' ? null : name);
          },
        ),
      ],
      if (cities.isNotEmpty) ...[
        title('Explore cities'),
        MovingRow(
          key: ValueKey('c$country'),
          height: 140,
          cardWidth: 180,
          speed: 0.5,
          count: cities.length,
          builder: (_, i) => tile(cities[i], i, Wish(town: cities[i], country: country),
              file: cityPhotos[country]![cities[i]]),
        ),
      ],
      title('Shortcuts'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(spacing: 8, children: [
          ActionChip(
              avatar: const Icon(Icons.favorite, color: Colors.red),
              label: const Text('Saved places'),
              onPressed: () => widget.onSearch(Wish(savedOnly: true, country: country))),
          ActionChip(
              avatar: const Icon(Icons.list, color: brandBlue),
              label: const Text('All places'),
              onPressed: () => widget.onSearch(Wish(country: country))),
        ]),
      ),
      const Padding(
        padding: EdgeInsets.all(16),
        child: Card(
          color: Color(0xFFFFF0D6),
          child: ListTile(
            leading: Icon(Icons.shield, color: brandOrange),
            title: Text('Stay safe'),
            subtitle: Text('Never send money before you have seen the room and met the owner.'),
          ),
        ),
      ),
    ]);
  }
}
