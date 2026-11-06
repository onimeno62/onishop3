import 'package:flutter/material.dart';

// Placeholder entry point.
//
// Owner constraint for this mission: NO screens, dashboards or UI work.
// This shell exists only so the package builds and launches; the database
// infrastructure is exercised through the integration test suite (see
// test/). App wiring (path_provider location, SQLCipher option, backup UI)
// arrives with the application-stage mission.
void main() {
  runApp(const OnishopPlaceholderApp());
}

class OnishopPlaceholderApp extends StatelessWidget {
  const OnishopPlaceholderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Onishop',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF101418),
        body: const Center(
          child: Text(
            'هسته دیتابیس آماده است — رابط کاربری در مرحله بعدی توسعه',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ),
      ),
    );
  }
}
