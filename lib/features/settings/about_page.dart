// About page (More group 6 scope: about + intro replay, D-150 C-8,
// design §27/§20.9, settings §14.11).
//
// Contains: app version, the intro replay action (a real route back into
// the approved carousel that never resets setup state), and the two
// reserved entries design §20.9 keeps explicitly disabled («کاربران و
// دسترسی‌ها»، «همگام‌سازی با سرور») shown as reserved with their reason —
// exactly as the approved source lists them.
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../../features/home/home_page.dart' show kAppVersion;
import '../../features/launch/launch_gate.dart';
import '../../features/launch/launch_root.dart';
import '../../features/onboarding/onboarding_state.dart';
import '../../features/shared/ltr_isolate.dart';
import '../../l10n/generated/app_localizations.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.aboutPageTitle,
            style: TextStyle(color: tokens.textPrimary, fontSize: 18)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(OniTokens.pageGutter),
          children: [
            _AboutRow(
              tokens: tokens,
              icon: Icons.info_outline,
              title: l10n.aboutVersionLabel,
              value: ltrIsolate(kAppVersion),
            ),
            const SizedBox(height: OniTokens.space8),
            Material(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(OniTokens.radiusControl),
              child: InkWell(
                borderRadius:
                    BorderRadius.circular(OniTokens.radiusControl),
                onTap: () => _replayIntro(context),
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: OniTokens.minTouchTarget,
                  ),
                  padding: const EdgeInsets.all(OniTokens.space12),
                  decoration: BoxDecoration(
                    borderRadius:
                        BorderRadius.circular(OniTokens.radiusControl),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.slideshow_outlined,
                          size: 20, color: tokens.textPrimary),
                      const SizedBox(width: OniTokens.space12),
                      Expanded(
                        child: Text(l10n.aboutReplayIntro,
                            style: TextStyle(
                                fontSize: 14, color: tokens.textPrimary)),
                      ),
                      Icon(Icons.chevron_left,
                          size: 18, color: tokens.textSecondary),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: OniTokens.space16),
            // Reserved rows (design §20.9: disabled + reserved).
            _ReservedRow(
              tokens: tokens,
              icon: Icons.manage_accounts_outlined,
              title: l10n.aboutReservedUsers,
            ),
            const SizedBox(height: OniTokens.space8),
            _ReservedRow(
              tokens: tokens,
              icon: Icons.sync_outlined,
              title: l10n.aboutReservedSync,
            ),
            const SizedBox(height: OniTokens.space8),
            Text(l10n.aboutReservedNote,
                style: TextStyle(
                    fontSize: 11,
                    color: tokens.textSecondary,
                    height: 1.7)),
          ],
        ),
      ),
    );
  }

  void _replayIntro(BuildContext context) {
    final services = AppScope.of(context);
    // Replay renders the approved carousel WITHOUT touching onboarding
    // progress or setup state (design §27).
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppScope(
          services: services,
          child: IntroReplayRoute(),
        ),
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({
    required this.tokens,
    required this.icon,
    required this.title,
    required this.value,
  });

  final OniTokens tokens;
  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints:
          const BoxConstraints(minHeight: OniTokens.minTouchTarget),
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusControl),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: tokens.textPrimary),
          const SizedBox(width: OniTokens.space12),
          Expanded(
            child: Text(title,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary)),
          ),
          Text(value,
              style: TextStyle(
                  fontSize: 13, color: tokens.textPrimary)),
        ],
      ),
    );
  }
}

class _ReservedRow extends StatelessWidget {
  const _ReservedRow({
    required this.tokens,
    required this.icon,
    required this.title,
  });

  final OniTokens tokens;
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      constraints:
          const BoxConstraints(minHeight: OniTokens.minTouchTarget),
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(OniTokens.radiusControl),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: tokens.textSecondary),
          const SizedBox(width: OniTokens.space12),
          Expanded(
            child: Text(title,
                style: TextStyle(
                    fontSize: 13, color: tokens.textSecondary)),
          ),
          Icon(Icons.block_outlined, size: 16, color: tokens.textSecondary),
          const SizedBox(width: OniTokens.space4),
          Text(
            l10n.offOption,
            style: TextStyle(
              // D-149: textPrimary on light surfaceSecondary.
              fontSize: 11,
              color: tokens.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Builds a fresh replay tree over the CURRENT services; the complete
/// stage state makes the replay controller inert — the carousel NEVER
/// reads/writes first-run progress (design §27: replayable at any time).
class IntroReplayRoute extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    return IntroReplayPage(
      result: LaunchResult(
        destination: LaunchDestination.shell,
        services: services,
        onboardingState: const OnboardingState(
          stage: OnboardingStage.complete,
        ),
      ),
    );
  }
}
