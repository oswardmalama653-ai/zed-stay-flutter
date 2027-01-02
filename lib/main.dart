import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'art.dart';
import 'auth.dart';
import 'back.dart';
import 'home.dart';
import 'welcome.dart';

// Public identifiers; access is controlled by the Firestore security rules.
const firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyBatlOVEEj815UPasrUJq1AhWM_0tG6jXU',
  appId: '1:58768451823:android:bfad7103dc32499a0b531a',
  messagingSenderId: '58768451823',
  projectId: 'zed-stay',
);

final messengerKey = GlobalKey<ScaffoldMessengerState>();

void say(String text) {
  messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Runs an action and shows a readable message if it fails.
Future<void> guard(Future<void> Function() action) async {
  try {
    await action();
  } on FirebaseAuthException catch (e) {
    say(e.message ?? e.code);
  } on FirebaseException catch (e) {
    say('That did not work: ${e.message ?? e.code}');
  } catch (e) {
    say('That did not work: $e');
  }
}

/// country -> town -> universities and colleges
Map<String, Map<String, List<String>>> towns = {};

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  final raw = jsonDecode(await rootBundle.loadString('assets/unis.json')) as Map<String, dynamic>;
  towns = raw.map((c, m) => MapEntry(
      c, (m as Map<String, dynamic>).map((t, v) => MapEntry(t, List<String>.from(v as List)))));
  runApp(const ZedStayApp());
}

class ZedStayApp extends StatelessWidget {
  const ZedStayApp({super.key});

  @override
  Widget build(BuildContext context) {
    final round = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    return MaterialApp(
      title: 'ZED STAY',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
      themeMode: ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: brandGreen)
            .copyWith(primary: brandGreen, secondary: brandOrange),
        scaffoldBackgroundColor: cream,
        appBarTheme: const AppBarTheme(
            backgroundColor: brandGreen,
            foregroundColor: Colors.white,
            titleTextStyle: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white)),
        filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
                backgroundColor: brandOrange, shape: round, padding: const EdgeInsets.all(14))),
        cardTheme: CardThemeData(color: Colors.white, elevation: 3, shape: round),
        navigationBarTheme: const NavigationBarThemeData(
            backgroundColor: Colors.white, indicatorColor: Color(0xFFFFD9B3)),
        inputDecorationTheme: const InputDecorationTheme(filled: true, fillColor: Colors.white),
      ),
      home: const Gate(),
    );
  }
}

/// Decides which screen to show: sign in, confirm email, or the app.
class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => GateState();
}

class GateState extends State<Gate> {
  Map<String, dynamic>? profile;
  bool loading = true;
  bool? wantsSignIn; // null while the welcome screen is showing

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    await guard(() async {
      var user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await user.reload();
        user = FirebaseAuth.instance.currentUser;
      }
      if (user == null) {
        profile = null;
        return;
      }
      if (user.emailVerified) await user.getIdToken(true);
      final d = await FirebaseFirestore.instance.collection('profiles').doc(user.uid).get();
      profile = d.exists ? {...d.data()!, 'id': user.uid} : null;
    });
    if (mounted) setState(() => loading = false);
  }

  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    wantsSignIn = null;
    await refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final user = FirebaseAuth.instance.currentUser;
    if (user == null && wantsSignIn == null) {
      return BackGuard(child: WelcomeScreen(onStart: (v) => setState(() => wantsSignIn = v)));
    }
    if (user == null || (profile == null && user.emailVerified)) {
      return BackGuard(
          // Signed out: back returns to the welcome screen.
          back: user != null
              ? null
              : () {
                  setState(() => wantsSignIn = null);
                  return true;
                },
          child: AuthScreen(onDone: refresh, startSignIn: wantsSignIn ?? false));
    }
    if (!user.emailVerified) {
      return BackGuard(child: VerifyScreen(email: user.email ?? '', onCheck: refresh, onSignOut: signOut));
    }
    if (profile == null) return BackGuard(child: AuthScreen(onDone: refresh));
    return HomeScreen(me: profile!, onSignOut: signOut, onDeleted: refresh);
  }
}
