// Resolved launch root: onboarding surfaces or the app shell.
//
// Replay intro (About → پخش دوباره معرفی) enters this tree with
// replay=true: it renders the carousel but NEVER mutates onboarding state
// (design §27: the intro can be replayed from settings at any time).
import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../onboarding/demo_choice_page.dart';
import '../onboarding/intro_page.dart';
import '../onboarding/onboarding_controller.dart';
import '../onboarding/onboarding_state.dart';
import '../onboarding/setup_wizard_page.dart';
import '../shell/shell_page.dart';
import 'launch_gate.dart' show LaunchDestination, LaunchResult;

class LaunchRoot extends StatefulWidget {
  const LaunchRoot({super.key, required this.result, this.replayIntro = false});

  final LaunchResult result;
  final bool replayIntro;

  @override
  State<LaunchRoot> createState() => _LaunchRootState();
}

class _LaunchRootState extends State<LaunchRoot> {
  late OnboardingController _controller;
  bool _showShell = false;

  @override
  void initState() {
    super.initState();
    _controller = OnboardingController(
      services: widget.result.services,
      theme: widget.result.services.theme,
      initialState: widget.result.onboardingState,
    );
    _showShell = widget.result.destination == LaunchDestination.shell &&
        !widget.replayIntro;
    if (widget.replayIntro) {
      // Replay: straight to the carousel, state untouched.
      _showShell = false;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _enterShell() {
    setState(() => _showShell = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_showShell) {
      return AppScope(
        services: _controller.services,
        child: ShellPage(onboarding: _controller),
      );
    }
    return AppScope(
      services: _controller.services,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          switch (_controller.state.stage) {
            case OnboardingStage.intro:
              return IntroPage(controller: _controller);
            case OnboardingStage.demoChoice:
              return DemoChoicePage(controller: _controller);
            case OnboardingStage.setup:
              return SetupWizardPage(
                controller: _controller,
                onFinished: _enterShell,
              );
            case OnboardingStage.complete:
              return ShellPage(onboarding: _controller);
          }
        },
      ),
    );
  }
}

/// Named entry used by the About page's intro replay.
class IntroReplayPage extends StatelessWidget {
  const IntroReplayPage({super.key, required this.result});

  final LaunchResult result;

  @override
  Widget build(BuildContext context) {
    return LaunchRoot(result: result, replayIntro: true);
  }
}
