import 'package:flutter/material.dart';

import 'l10n/generated/app_localizations.dart';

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
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const PlaceholderHome(),
    );
  }
}

/// Own build context sits below MaterialApp, so localized lookups resolve.
class PlaceholderHome extends StatelessWidget {
  const PlaceholderHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101418),
      body: Center(
        child: Text(
          AppLocalizations.of(context)!.databaseCoreReadyMessage,
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
      ),
    );
  }
}
