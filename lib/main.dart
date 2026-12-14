// oniShop application entry point (Module 2 — app shell).
//
// Wires the approved launch gate → onboarding → shell flow with the
// single D-146 skin (Light/Dark/System modes), Persian RTL localizations
// and the resolved theme mode. Everything else (path_provider location,
// services) is created inside LaunchGate.
import 'package:flutter/material.dart';

import 'app/theme/oni_tokens.dart';
import 'app/theme/theme_controller.dart';
import 'features/launch/launch_gate.dart';
import 'l10n/generated/app_localizations.dart';

void main() {
  runApp(const OniShopApp());
}

class OniShopApp extends StatefulWidget {
  const OniShopApp({super.key});

  @override
  State<OniShopApp> createState() => _OniShopAppState();
}

class _OniShopAppState extends State<OniShopApp> {
  final ThemeController _themeController = ThemeController();

  @override
  void initState() {
    super.initState();
    _themeController.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    _themeController.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Persian is the default and the whole app is RTL (persian-ui.md).
      locale: const Locale('fa'),
      // One D-146 skin; Light/Dark/System are its modes (D-133/D-146).
      theme: OniTokens.light.themeData(),
      darkTheme: OniTokens.dark.themeData(),
      themeMode: _themeController.materialMode,
      home: LaunchGate(theme: _themeController),
    );
  }
}
