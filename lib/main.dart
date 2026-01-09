import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:unihubai/firebase_options.dart';
import 'package:unihubai/gate.dart';
import 'package:flutter/services.dart';

void main() async {
  // 1. Initialisation des bindings pour le async
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Chargement sécurisé du fichier .env
  try {
    await dotenv.load(fileName: ".env");
    if (kDebugMode) print("Dotenv chargé avec succès !");
  } catch (e) {
    if (kDebugMode) print("Erreur critique .env : $e");
  }

  // 3. Initialisation Firebase (sauf sur Linux)
  if (!Platform.isLinux) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Applique le style transparent à la barre de notification
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF131314),
    ));

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Uni Hub Ai",
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF131314),
      ),
      home: const GateBuilder(),
    );
  }
}