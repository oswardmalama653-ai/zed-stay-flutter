import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home.dart';
import 'landing.dart';
import 'main.dart';
import 'widgets.dart';

/// Rooms added since the person last looked that fit their town and budget.
List<Me> newMatches(List<Me> rows, String town, num max, int since) => rows
    .where((l) =>
        l['approved'] == true &&
        (town.isEmpty || l['town'] == town) &&
        (l['price'] as num) <= max &&
        ((l['created'] ?? 0) as num) > since)
    .toList();

/// A free in-app alert, kept on the phone. It is checked when the app is opened.
class RoomAlert extends StatefulWidget {
  final List<Me> rows;
  final String country;
  final void Function(Wish) onSearch;
  const RoomAlert({super.key, required this.rows, required this.country, required this.onSearch});
  @override
  State<RoomAlert> createState() => _RoomAlertState();
}

class _RoomAlertState extends State<RoomAlert> {
  String town = '';
  int max = 0, since = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        town = p.getString('alertTown') ?? '';
        max = p.getInt('alertMax') ?? 0;
        since = p.getInt('alertSince') ?? 0;
      });
    });
  }

  Future<void> store() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('alertTown', town);
    await p.setInt('alertMax', max);
    await p.setInt('alertSince', since);
  }

  Future<void> edit() async {
    final price = await ask(context, 'Highest rent you can pay? (0 turns the alert off)',
        initial: max == 0 ? '' : '$max', type: TextInputType.number);
    final n = int.tryParse(price ?? '');
    if (n == null || n < 0 || !mounted) return;
    final where = n == 0
        ? ''
        : await ask(context, 'Which town? (leave empty for any town)', initial: town);
    if (where == null || !mounted) return;
    final towns_ = (towns[widget.country] ?? {}).keys;
    final match = towns_.where((t) => t.toLowerCase() == where.toLowerCase());
    if (where.isNotEmpty && match.isEmpty) return say('We do not know that town. Check the spelling.');
    setState(() {
      max = n;
      town = match.isEmpty ? '' : match.first;
      since = DateTime.now().millisecondsSinceEpoch;
    });
    await store();
  }

  @override
  Widget build(BuildContext context) {
    final found = max == 0 ? <Me>[] : newMatches(widget.rows, town, max, since);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Card(
        color: found.isEmpty ? Colors.white : const Color(0xFFDFF5E8),
        child: ListTile(
          leading: const Icon(Icons.notifications_active, color: Colors.deepOrange),
          title: Text(max == 0
              ? 'Set a free room alert'
              : found.isEmpty
                  ? 'Alert on: no new rooms yet'
                  : '${found.length} new ${found.length == 1 ? 'room matches' : 'rooms match'}'),
          subtitle: Text(max == 0
              ? 'See new rooms in your budget when you open the app.'
              : 'Up to $max${town.isEmpty ? '' : ' in $town'}. Tap to ${found.isEmpty ? 'change' : 'see'}.'),
          trailing: IconButton(tooltip: 'Edit alert', icon: const Icon(Icons.edit), onPressed: edit),
          onTap: () async {
            if (found.isEmpty) return edit();
            final wish = Wish(town: town, country: widget.country, maxPrice: max);
            setState(() => since = DateTime.now().millisecondsSinceEpoch);
            await store();
            widget.onSearch(wish);
          },
        ),
      ),
    );
  }
}
