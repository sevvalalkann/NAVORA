
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';

import 'firebase_options.dart';
import 'screens/ana_ekran.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await FirebaseAppCheck.instance.activate(
    providerAndroid: const AndroidDebugProvider(),
  );

  runApp(const NavoraApp());
}

class NavoraApp extends StatelessWidget {
  const NavoraApp({super.key});

  static const Color bordo = Color(0xFF481E2B);
  static const Color bakir = Color(0xFFA65D43);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NAVORA',
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF4E9DC),
        colorScheme: ColorScheme.fromSeed(
          seedColor: bordo,
          primary: bordo,
          secondary: bakir,
        ),
        useMaterial3: true,
      ),
      home: const AnaEkran(),
    );
  }
}
