import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:unihubai/auth/login.dart';
import 'package:unihubai/pages/home.dart';

class GateBuilder extends StatefulWidget {
  const GateBuilder({super.key});

  @override
  State<GateBuilder> createState() => _GateBuilderState();
}

class _GateBuilderState extends State<GateBuilder> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(), 
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasData) {
          return Home();
        }
        return Login();
      }
    );
  }
}