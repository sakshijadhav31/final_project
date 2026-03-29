import 'package:ai_base_cultural_heritage_preservation_platform/LoginScreen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'Home.dart';

Future<void> main() async {
  // Flutter bindings initialize karne garjeche aahe
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase initialize karne
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Cultural Heritage AR",
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        useMaterial3: true, // Modern UI sathi
      ),
      // Parat AuthCheck set kela aahe
      home: const AuthCheck(),
    );
  }
}

// Ha class thartov ki user login aahe ki nahi
class AuthCheck extends StatelessWidget {
  const AuthCheck({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      // Firebase cha auth state check karto
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Jar data load hot asel tar loading circle dakhva
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Jar user kade data (uid) asel tar to Home screen var jail
        if (snapshot.hasData) {
          return const Home();
        }

        // Jar user login nase tar LoginScreen var jail
        return const LoginScreen();
      },
    );
  }
}
