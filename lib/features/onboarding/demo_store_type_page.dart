// Demo store-type selection surface (onboarding §§4.3/9.3-B/10.3).
//
// The approved wireframe selects a store type from the SUPPORTED profile
// catalog before the explicit creation confirmation. In this build neither
// the profile catalog nor the demo-data domain service (isolation +
// scope-preview deletion) exists, so:
//  - no profile is invented, hard-coded or implied (§9.3: "Do not invent,
//    hard-code, or imply a profile that is not available");
//  - the creation operation is NOT exposed at all: the surface renders the
//    DS-6 disabled/unavailable state with the honest reason and only the
//    safe actions (back / real-store setup).
// No demo record can be created from this screen; Demo Home, the deletion
// preview and the deletion confirmation are therefore unreachable and are
// deliberately not implemented (no fake flows).
import 'package:flutter/material.dart';

import '../../app/theme/oni_tokens.dart';
import '../../features/shared/state_views.dart';
import '../../l10n/generated/app_localizations.dart';
import 'onboarding_controller.dart';

class DemoStoreTypePage extends StatelessWidget {
  const DemoStoreTypePage({super.key, this.controller});

  final OnboardingController? controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.demoStoreTypeTitle,
            style: TextStyle(color: tokens.textPrimary)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(OniTokens.space16),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StateMessageView(
                        kind: SharedStateKind.disabled,
                        title: l10n.demoStoreTypeUnavailableTitle,
                        explanation:
                            l10n.demoStoreTypeUnavailableExplanation,
                      ),
                    ],
                  ),
                ),
              ),
              // Safe actions only: no create button exists here.
              FilledButton(
                onPressed: () {
                  if (controller != null) {
                    controller!.chooseRealStore();
                  } else {
                    Navigator.of(context).pop();
                  }
                },
                style: FilledButton.styleFrom(
                  minimumSize:
                      const Size.fromHeight(OniTokens.minTouchTarget),
                ),
                child: Text(l10n.demoUnavailableRealSetup),
              ),
              const SizedBox(height: OniTokens.space8),
              SizedBox(
                height: OniTokens.minTouchTarget,
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.cancelAction),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
