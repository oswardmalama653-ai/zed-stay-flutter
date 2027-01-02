import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Wraps a first-level screen. The phone's back button runs [back] if there is
/// somewhere to go back to, and otherwise asks before closing the app.
class BackGuard extends StatelessWidget {
  final bool Function()? back;
  final Widget child;
  const BackGuard({super.key, this.back, required this.child});

  Future<void> handle(BuildContext context) async {
    if (back != null && back!()) return;
    final leave = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: const Text('Exit ZED STAY?'),
              content: const Text('Do you want to close the app?'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Stay')),
                FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Exit')),
              ],
            ));
    if (leave == true) await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) handle(context);
        },
        child: child,
      );
}
