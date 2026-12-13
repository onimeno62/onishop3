// Demo environment choice (onboarding §§4.3/9.3/10.3).
//
// Two clearly separated paths: the sample path is visually tagged
// «آزمایشی» and the real-store path is the safe primary route. Choosing
// the demo path leads to the store-type surface, which in this build
// honestly reports that the demo environment is unavailable (its domain
// isolation/deletion service is not implemented — the unsafe creation is
// never faked with UI logic).
import 'package:flutter/material.dart';

import '../../app/theme/oni_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'demo_store_type_page.dart';
import 'onboarding_controller.dart';

class DemoChoicePage extends StatelessWidget {
  const DemoChoicePage({super.key, required this.controller});

  final OnboardingController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
                vertical: OniTokens.space8, horizontal: OniTokens.space16),
            child: TextButton(
              // Skip: straight to guided setup, no demo record is created.
              onPressed: controller.chooseRealStore,
              child: Text(l10n.introSkip),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(OniTokens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: OniTokens.space24),
              Text(
                l10n.demoChoiceTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: OniTokens.space8),
              Text(
                l10n.demoChoiceExplanation,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: tokens.textSecondary,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: OniTokens.space32),
              // Demo path choice row (tagged, secondary route).
              _ChoiceCard(
                tokens: tokens,
                icon: Icons.science_outlined,
                title: l10n.demoChoiceDemo,
                trailingTag: l10n.demoChoiceDemoTag,
                isPrimary: false,
                onTap: () => _openDemoStoreType(context),
              ),
              const SizedBox(height: OniTokens.space12),
              // Real-store path: the safe primary route.
              _ChoiceCard(
                tokens: tokens,
                icon: Icons.store_outlined,
                title: l10n.demoChoiceReal,
                isPrimary: true,
                onTap: controller.chooseRealStore,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDemoStoreType(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DemoStoreTypePage(controller: controller),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.tokens,
    required this.icon,
    required this.title,
    required this.isPrimary,
    required this.onTap,
    this.trailingTag,
  });

  final OniTokens tokens;
  final IconData icon;
  final String title;
  final bool isPrimary;
  final String? trailingTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isPrimary ? tokens.primaryContainer : tokens.surface,
      borderRadius: BorderRadius.circular(OniTokens.radiusCard),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        child: Container(
          // Thin border instead of strong elevation (D-146 §4).
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(OniTokens.radiusCard),
            border: Border.all(color: tokens.border),
          ),
          padding: const EdgeInsets.all(OniTokens.space16),
          constraints: const BoxConstraints(
            minHeight: OniTokens.minTouchTarget,
          ),
          child: Row(
            children: [
              Icon(icon, size: 24, color: tokens.textPrimary),
              const SizedBox(width: OniTokens.space12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight:
                        isPrimary ? FontWeight.w700 : FontWeight.w500,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              if (trailingTag != null) ...[
                const SizedBox(width: OniTokens.space8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: OniTokens.space8, vertical: 2),
                  decoration: BoxDecoration(
                    color: tokens.surfaceSecondary,
                    borderRadius:
                        BorderRadius.circular(OniTokens.radiusControl),
                  ),
                  child: Text(
                    trailingTag!,
                    style: TextStyle(
                      fontSize: 11,
                      // D-149: textPrimary on light surfaceSecondary.
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
