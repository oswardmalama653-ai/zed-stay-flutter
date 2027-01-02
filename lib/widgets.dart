import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data.dart';
import 'main.dart';

const gap = SizedBox(height: 12);

Widget field(TextEditingController c, String label,
        {TextInputType? type, bool secret = false, int? max, String? hint, ValueChanged<String>? onChanged,
        ValueChanged<String>? onSubmitted}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: type,
        obscureText: secret,
        maxLength: max,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
            labelText: label, hintText: hint, counterText: '', border: const OutlineInputBorder()),
      ),
    );

Widget picker(String label, String value, Map<String, String> items, ValueChanged<String> onChanged) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            isDense: true,
            items: [for (final e in items.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
            onChanged: (v) => onChanged(v ?? value),
          ),
        ),
      ),
    );

/// Every country, in a list you can search by name.
Widget countryPicker(String label, String value, ValueChanged<String> onChanged) => Builder(
    builder: (context) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () async {
              final r = await showModalBottomSheet<String>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => _Search(label, countries.keys.toList(), typed: false));
              if (r != null) onChanged(r);
            },
            child: InputDecorator(
              decoration: InputDecoration(
                  labelText: label,
                  border: const OutlineInputBorder(),
                  suffixIcon: const Icon(Icons.search)),
              child: Text(value),
            ),
          ),
        ));

/// A text field that opens a searchable list.
Widget chooser(BuildContext context, String label, String value, List<String> options,
        ValueChanged<String> onChanged) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () async {
          final r = await showModalBottomSheet<String>(
              context: context, isScrollControlled: true, builder: (_) => _Search(label, options));
          if (r != null) onChanged(r);
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            suffixIcon: value.isEmpty
                ? const Icon(Icons.search)
                : IconButton(icon: const Icon(Icons.close), onPressed: () => onChanged('')),
          ),
          child: Text(value.isEmpty ? 'Any' : value),
        ),
      ),
    );

class _Search extends StatefulWidget {
  final String label;
  final List<String> options;
  final bool typed; // may the person use a word that is not in the list?
  const _Search(this.label, this.options, {this.typed = true});
  @override
  State<_Search> createState() => _SearchState();
}

class _SearchState extends State<_Search> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final show = widget.options.where((o) => o.toLowerCase().contains(q.toLowerCase())).toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * .7,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(labelText: widget.typed ? 'Search or type: ${widget.label}' : 'Search: ${widget.label}'),
              onChanged: (v) => setState(() => q = v),
            ),
          ),
          Expanded(
            child: ListView(children: [
              if (widget.typed && q.trim().isNotEmpty)
                ListTile(title: Text('Use "${q.trim()}"'), onTap: () => Navigator.pop(context, q.trim())),
              for (final o in show.take(300))
                ListTile(title: Text(o), onTap: () => Navigator.pop(context, o)),
            ]),
          ),
        ]),
      ),
    );
  }
}

Future<void> open(String url) => guard(() async {
      if (!await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
        say('No app on this phone can open that.');
      }
    });

String digits(String phone) => phone.replaceAll(RegExp(r'\D'), '');

Future<String?> ask(BuildContext context, String title,
    {String initial = '', bool secret = false, TextInputType? type}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(controller: c, obscureText: secret, keyboardType: type, autofocus: true),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('OK')),
      ],
    ),
  );
}
