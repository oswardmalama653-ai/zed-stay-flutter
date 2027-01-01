import 'package:flutter/material.dart';

import 'art.dart';

/// What the person asked for on the home page.
class Wish {
  final String text, kind, uni, town;
  final bool savedOnly;
  const Wish({this.text = '', this.kind = '', this.uni = '', this.town = '', this.savedOnly = false});
}

const _kinds = [
  ('Boarding house', Icons.home_rounded, brandGreen),
  ('Apartment', Icons.apartment, brandBlue),
  ('Lodge', Icons.cabin, brandOrange),
  ('Hotel', Icons.hotel, Color(0xFF8E24AA)),
  ('Guest house', Icons.villa, Color(0xFFD81B60)),
  ('Hostel', Icons.bunk_bed, Color(0xFF00897B)),
];

const _campuses = [
  ('UNZA', 'University of Zambia', photoLusaka),
  ('CBU', 'Copperbelt University', photoCbu),
  ('Mulungushi', 'Mulungushi University', photoHostel),
];

const _towns = [
  ('Lusaka', photoDowntown),
  ('Kitwe', photoKitwe),
  ('Livingstone', photoLivingstone),
];

class Landing extends StatefulWidget {
  final String name;
  final bool student;
  final void Function(Wish) onSearch;
  const Landing({super.key, required this.name, required this.student, required this.onSearch});
  @override
  State<Landing> createState() => _LandingState();
}

class _LandingState extends State<Landing> {
  final box = TextEditingController();

  @override
  void dispose() {
    box.dispose();
    super.dispose();
  }

  void go() => widget.onSearch(Wish(text: box.text.trim()));

  Widget title(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
        child: Text(t, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
      );

  Widget row(double height, double width, List<(String, String, Wish)> items) => SizedBox(
        height: height,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            for (final (i, c) in items.indexed)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GestureDetector(
                  onTap: () => widget.onSearch(c.$3),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      width: width,
                      child: Picture(
                        file: c.$2,
                        look: i + 1,
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(c.$1,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final first = widget.name.trim().split(' ').first;
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      SizedBox(
        height: 260,
        child: Picture(
          file: photoLusaka,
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
                    onTap: () => widget.onSearch(Wish(kind: name)),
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
      if (widget.student) ...[
        title('Near your campus'),
        row(150, 200, [for (final c in _campuses) (c.$1, c.$3, Wish(uni: c.$2))]),
      ],
      title('Explore towns'),
      row(130, 170, [for (final t in _towns) (t.$1, t.$2, Wish(town: t.$1))]),
      title('Shortcuts'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(spacing: 8, children: [
          ActionChip(
              avatar: const Icon(Icons.favorite, color: Colors.red),
              label: const Text('Saved places'),
              onPressed: () => widget.onSearch(const Wish(savedOnly: true))),
          ActionChip(
              avatar: const Icon(Icons.list, color: brandBlue),
              label: const Text('All places'),
              onPressed: () => widget.onSearch(const Wish())),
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
