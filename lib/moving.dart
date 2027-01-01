import 'dart:async';

import 'package:flutter/material.dart';

/// A row of cards that slides by on its own and stops while a finger is on it.
class MovingRow extends StatefulWidget {
  final double height, cardWidth, speed;
  final int count;
  final Widget Function(BuildContext, int) builder;
  const MovingRow(
      {super.key,
      required this.height,
      required this.cardWidth,
      required this.count,
      required this.builder,
      this.speed = 0.7});
  @override
  State<MovingRow> createState() => _MovingRowState();
}

class _MovingRowState extends State<MovingRow> {
  final controller = ScrollController();
  late final Timer timer;
  DateTime waitUntil = DateTime(0);
  bool touching = false;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      if (!mounted || !controller.hasClients || touching || DateTime.now().isBefore(waitUntil)) return;
      if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) return;
      controller.jumpTo(controller.offset + widget.speed);
    });
  }

  @override
  void dispose() {
    timer.cancel();
    controller.dispose();
    super.dispose();
  }

  void release() {
    touching = false;
    waitUntil = DateTime.now().add(const Duration(seconds: 2));
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: widget.height,
        child: widget.count == 0
            ? null
            : Listener(
                onPointerDown: (_) => touching = true,
                onPointerUp: (_) => release(),
                onPointerCancel: (_) => release(),
                // no item limit: the list starts again after the last card
                child: ListView.builder(
                  controller: controller,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(left: 16),
                  itemExtent: widget.cardWidth + 12,
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: widget.builder(context, i % widget.count),
                  ),
                ),
              ),
      );
}
