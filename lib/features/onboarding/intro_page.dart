// Introduction carousel (onboarding §§4.2/9.2/10.2, design §27 section 1).
//
// Four approved pages, one sentence each, «رد کردن» visible on every page,
// page-progress dots, previous/next with RTL direction. Skipping moves to
// the demo choice and does NOT mark setup complete.
import 'package:flutter/material.dart';

import '../../app/theme/oni_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'onboarding_controller.dart';

class IntroPage extends StatefulWidget {
  const IntroPage({super.key, required this.controller});

  final OnboardingController controller;

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage> {
  final PageController _pageController = PageController();
  int _page = 0;

  static const int _pageCount = 4;

  void _next() {
    if (_page == _pageCount - 1) {
      widget.controller.completeIntro();
    } else {
      // RTL swipe: previous page is to the RIGHT in Persian flow.
      _pageController.previousPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  void _back() {
    if (_page == 0) return;
    _pageController.nextPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    final pages = [
      (
        l10n.introPage1Title,
        l10n.introPage1Body,
        Icons.point_of_sale_outlined
      ),
      (
        l10n.introPage2Title,
        l10n.introPage2Body,
        Icons.inventory_2_outlined
      ),
      (l10n.introPage3Title, l10n.introPage3Body, Icons.people_outline),
      (l10n.introPage4Title, l10n.introPage4Body, Icons.wifi_off_outlined),
    ];
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(l10n.introTitle,
            style: TextStyle(color: tokens.textPrimary)),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
                vertical: OniTokens.space8, horizontal: OniTokens.space16),
            child: TextButton(
              onPressed: widget.controller.skipIntro,
              child: Text(l10n.introSkip),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pageCount,
                // RTL content flow: swiping forward goes visually right.
                reverse: true,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) {
                  final (title, body, icon) = pages[index];
                  return Padding(
                    padding: const EdgeInsets.all(OniTokens.space32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, size: 72, color: tokens.primary),
                        const SizedBox(height: OniTokens.space24),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: OniTokens.space8),
                        Text(
                          body,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: tokens.textSecondary,
                            height: 1.7,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(OniTokens.space16),
              child: Row(
                children: [
                  TextButton(
                    onPressed: _page == 0 ? null : _back,
                    child: Text(l10n.introBack),
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _pageCount; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: OniTokens.space4),
                            child: Icon(
                              i == _page
                                  ? Icons.circle
                                  : Icons.circle_outlined,
                              size: 10,
                              color: i == _page
                                  ? tokens.primary
                                  : tokens.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: _next,
                    style: FilledButton.styleFrom(
                      minimumSize:
                          const Size(120, OniTokens.minTouchTarget),
                    ),
                    child: Text(
                      _page == _pageCount - 1
                          ? l10n.wizardContinue
                          : l10n.introNext,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
