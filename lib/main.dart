import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth.dart';
import 'home.dart';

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
    const green = Color(0xFF0F3D2E);
    return MaterialApp(
      title: 'ZED STAY',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
      theme: ThemeData(colorSchemeSeed: green, useMaterial3: true),
      darkTheme: ThemeData(colorSchemeSeed: green, useMaterial3: true, brightness: Brightness.dark),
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
    await refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || (profile == null && user.emailVerified)) {
      return AuthScreen(onDone: refresh);
    }
    if (!user.emailVerified) {
      return VerifyScreen(email: user.email ?? '', onCheck: refresh, onSignOut: signOut);
    }
    if (profile == null) return AuthScreen(onDone: refresh);
    return HomeScreen(me: profile!, onSignOut: signOut, onDeleted: refresh);
  }
}
