import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data.dart';
import 'home.dart';
import 'landing.dart';
import 'listing_card.dart';
import 'main.dart';
import 'smart.dart';
import 'widgets.dart';

class SearchPage extends StatefulWidget {
  final Me me;
  final List<Me> rows;
  final Set<String> saved;
  final Future<void> Function() onRefresh;
  final void Function(String) onSave;
  final VoidCallback? onMore;
  final Wish? wish;
  const SearchPage(
      {super.key,
      required this.me,
      required this.rows,
      required this.saved,
      required this.onRefresh,
      required this.onSave,
      this.onMore,
      this.wish});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late String country;
  String uni = '', town = '', kind = '', gender = '', sort = '', area = '';
  final maxPrice = TextEditingController();
  final must = <String>{};
  bool savedOnly = false;
  final words = TextEditingController();
  List<String> recent = [];
  final compare = <String>[];
  Set<String>? verified; // loaded when "Verified landlords only" is first used
  bool verifiedOnly = false;

  @override
  void initState() {
    super.initState();
    country = countries.containsKey(widget.me['country']) ? widget.me['country'] as String : 'Zambia';
    final home = (widget.me['home'] ?? '') as String;
    if ((towns[country] ?? {}).containsKey(home)) {
      town = home;
    } else if (widget.me['role'] == 'student') {
      uni = home;
    }
    final w = widget.wish;
    if (w != null) {
      // A choice made on the home page replaces the profile's town or university.
      if (countries.containsKey(w.country)) country = w.country;
      uni = w.uni;
      town = w.town;
      kind = w.kind;
      savedOnly = w.savedOnly;
      if (w.maxPrice > 0) maxPrice.text = '${w.maxPrice}';
      words.text = w.text;
    }
    loadRecent();
  }

  Future<void> loadRecent() async {
    final p = await SharedPreferences.getInstance();
    var list = p.getStringList('recent') ?? [];
    if (widget.wish != null) {
      list = addRecent(list, widget.wish!.text);
      await p.setStringList('recent', list);
    }
    if (mounted) setState(() => recent = list);
  }

  Future<void> remember(String term) async {
    setState(() => recent = addRecent(recent, term));
    final p = await SharedPreferences.getInstance();
    await p.setStringList('recent', recent);
  }

  Future<void> onlyVerified(bool on) async {
    if (on && verified == null) {
      await guard(() async {
        final s = await FirebaseFirestore.instance.collection('verified').get();
        verified = {for (final d in s.docs) d.id};
      });
      if (verified == null) return; // could not load
    }
    if (mounted) setState(() => verifiedOnly = on);
  }

  void toggleCompare(String id) {
    if (!compare.contains(id) && compare.length >= 3) return say('You can compare up to 3 places.');
    setState(() => compare.contains(id) ? compare.remove(id) : compare.add(id));
  }

  void clearFilters() => setState(() {
        uni = town = area = kind = gender = sort = '';
        words.clear();
        maxPrice.clear();
        must.clear();
        savedOnly = verifiedOnly = false;
      });

  bool has(Object? a, String b) => b.isEmpty || '${a ?? ''}'.toLowerCase().contains(b.toLowerCase());

  @override
  Widget build(BuildContext context) {
    final map = towns[country] ?? {};
    final unis = (town.isNotEmpty && map[town] != null ? map[town]! : map.values.expand((v) => v))
        .toSet()
        .toList()
      ..sort();
    final student = widget.me['role'] == 'student';
    final limit = num.tryParse(maxPrice.text) ?? double.infinity;
    final show = widget.rows
        .where((l) =>
            l['approved'] == true &&
            words.text.toLowerCase().split(' ').every((q) => has(
                '${l['name']} ${l['area']} ${l['town']} ${l['uni']} ${l['kind']} ${l['details']}', q)) &&
            (l['country'] ?? 'Zambia') == country &&
            has(l['uni'], uni) &&
            has(l['town'], town) &&
            has(l['area'], area) &&
            (kind.isEmpty || l['kind'] == kind) &&
            (l['price'] as num) <= limit &&
            (gender.isEmpty || l['gender'] == null || l['gender'] == '' || l['gender'] == gender) &&
            must.every((a) => ((l['amen'] ?? []) as List).contains(a)) &&
            (!savedOnly || widget.saved.contains(l['id'])) &&
            (!verifiedOnly || verified!.contains(l['owner'])))
        .toList();
    if (sort == 'low') show.sort((a, b) => (a['price'] as num).compareTo(b['price'] as num));
    if (sort == 'walk') {
      show.sort((a, b) => ((a['walk'] ?? 999) as num).compareTo((b['walk'] ?? 999) as num));
    }
    // Paying landlords come first; the rest keep the chosen order.
    final ordered = [
      ...show.where((l) => l['featured'] == true),
      ...show.where((l) => l['featured'] != true),
    ];
    final place = [area, uni, town, country].where((s) => s.isNotEmpty).join(', ');
    final chosen = widget.rows.where((l) => compare.contains(l['id'])).toList();
    final filtered = '$uni$town$area$kind$gender${words.text}${maxPrice.text}'.isNotEmpty ||
        must.isNotEmpty ||
        savedOnly ||
        verifiedOnly;
    final list = RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(padding: const EdgeInsets.all(12), children: [
        const Text('Never send money before you have seen the room and met the owner.'),
        gap,
        field(words, 'Search by name, area or word',
            onChanged: (_) => setState(() {}), onSubmitted: remember),
        if (recent.isNotEmpty && words.text.isEmpty)
          Wrap(spacing: 8, children: [
            for (final r in recent)
              ActionChip(
                  avatar: const Icon(Icons.history, size: 18),
                  label: Text(r),
                  onPressed: () => setState(() => words.text = r)),
          ]),
        ExpansionTile(title: const Text('More filters'), children: [
          const SizedBox(height: 8),
          countryPicker('Country', country, (v) => setState(() {
                country = v;
                uni = town = area = '';
                compare.clear();
              })),
          if (student) chooser(context, 'Near my university', uni, unis, (v) => setState(() => uni = v)),
          chooser(context, 'Town', town, map.keys.toList()..sort(), (v) => setState(() {
                town = v;
                uni = area = '';
              })),
          picker('Type', kind, {'': 'Any type', for (final k in kinds) k: k}, (v) => setState(() => kind = v)),
          field(maxPrice, 'Highest price (${countries[country]!.currency})',
              type: TextInputType.number, onChanged: (_) => setState(() {})),
          picker('Who it is for', gender, const {'': 'Anyone', 'Female': 'Female', 'Male': 'Male'},
              (v) => setState(() => gender = v)),
          Wrap(spacing: 8, children: [
            for (final a in amenities)
              FilterChip(
                  label: Text(a),
                  selected: must.contains(a),
                  onSelected: (on) => setState(() => on ? must.add(a) : must.remove(a))),
            FilterChip(
                label: const Text('Saved only'),
                selected: savedOnly,
                onSelected: (on) => setState(() => savedOnly = on)),
            FilterChip(
                label: const Text('Verified landlords only'),
                selected: verifiedOnly,
                onSelected: onlyVerified),
          ]),
          gap,
        ]),
        if (campusAreas[uni] != null)
          Wrap(spacing: 8, children: [
            for (final a in campusAreas[uni]!)
              ChoiceChip(
                  label: Text(a), selected: area == a, onSelected: (on) => setState(() => area = on ? a : '')),
          ]),
        OutlinedButton.icon(
            icon: const Icon(Icons.map),
            label: const Text('Open this area in Google Maps'),
            onPressed: () => open(
                'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(place)}')),
        gap,
        Wrap(spacing: 8, children: [
          for (final e in const {'': 'Newest', 'low': 'Cheapest', 'walk': 'Closest to campus'}.entries)
            ChoiceChip(
                label: Text(e.value), selected: sort == e.key, onSelected: (_) => setState(() => sort = e.key)),
        ]),
        Row(children: [
          Expanded(child: Text('${show.length} ${show.length == 1 ? 'place' : 'places'} found')),
          if (filtered) TextButton(onPressed: clearFilters, child: const Text('Clear filters')),
        ]),
        if (show.isEmpty)
          const Padding(padding: EdgeInsets.all(16), child: Text('No places match yet. Change a filter.')),
        for (final l in ordered)
          ListingCard(
              key: ValueKey(l['id']),
              listing: l,
              me: widget.me,
              saved: widget.saved.contains(l['id']),
              onSave: () => widget.onSave(l['id'] as String),
              comparing: compare.contains(l['id']),
              onCompare: () => toggleCompare(l['id'] as String),
              onChanged: widget.onRefresh),
        if (widget.onMore != null)
          TextButton(onPressed: widget.onMore, child: const Text('Load more places')),
      ]),
    );
    return Column(children: [
      Expanded(child: list),
      if (chosen.isNotEmpty)
        Material(
          elevation: 8,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(children: [
              Expanded(
                  child: FilledButton(
                      onPressed: chosen.length < 2
                          ? null
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => CompareScreen(places: chosen, country: country))),
                      child: Text(chosen.length < 2 ? 'Choose one more' : 'Compare ${chosen.length} places'))),
              IconButton(
                  tooltip: 'Stop comparing',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(compare.clear)),
            ]),
          ),
        ),
    ]);
  }
}
