// Explicit module-unavailable state (DS-6 disabled pattern).
//
// Fixed approved slots (Sales, Products) and any destination whose owning
// module ships in a later Stage 1 module resolve here. The page carries no
// fabricated content, no fake data and no dead action — it states the
// fact and nothing else.
import 'package:flutter/material.dart';

import '../../app/theme/oni_tokens.dart';
import '../../features/shared/state_views.dart';
import '../../l10n/generated/app_localizations.dart';

class ModuleUnavailablePage extends StatelessWidget {
  const ModuleUnavailablePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(OniTokens.space16),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StateMessageView(
                  kind: SharedStateKind.disabled,
                  title: l10n.moduleNotAvailableTitle,
                  explanation: l10n.moduleNotAvailableExplanation,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
