import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/ads/banner_ad_bar.dart';
import 'core/ads/fullscreen_ads.dart';
import 'core/l10n/strings.dart';
import 'core/state/app_state.dart';
import 'core/theme/app_theme.dart';
import 'features/about/disclaimer_page.dart';
import 'features/guide/guide_pages.dart';
import 'features/exam/exam_page.dart';
import 'features/home/home_page.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/paywall/paywall_page.dart';
import 'core/billing/billing.dart';
import 'features/practice/practice_page.dart';
import 'features/quiz/quiz_page.dart';
import 'features/quiz/results_page.dart';
import 'features/quiz/session.dart';
import 'features/review/review_page.dart';
import 'features/search/search_page.dart';
import 'features/settings/settings_page.dart';
import 'features/stats/stats_page.dart';
import 'package:clock/clock.dart';

final _router = GoRouter(
  initialLocation: '/home',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _Shell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/home', builder: (_, _) => const HomePage())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/practice', builder: (_, _) => const PracticePage()),
          ],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/exam', builder: (_, _) => const ExamPage())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/review', builder: (_, _) => const ReviewPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/quiz',
      builder: (_, state) => QuizPage(config: state.extra as QuizConfig),
    ),
    GoRoute(
      path: '/results',
      builder: (_, state) => ResultsPage(outcome: state.extra as QuizOutcome),
    ),
    GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
    GoRoute(
      path: '/paywall',
      builder: (_, state) =>
          PaywallPage(args: state.extra as PaywallArgs? ?? const PaywallArgs()),
    ),
    GoRoute(path: '/whatsnew', builder: (_, _) => const WhatsNewPage()),
    GoRoute(path: '/guides', builder: (_, _) => const StudyGuidesPage()),
    GoRoute(path: '/disclaimer', builder: (_, _) => const DisclaimerPage()),
    GoRoute(path: '/search', builder: (_, _) => const SearchPage()),
    GoRoute(path: '/stats', builder: (_, _) => const StatsPage()),
  ],
);

class CdlPrepApp extends ConsumerWidget {
  const CdlPrepApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    ref.watch(billingProvider); // starts billing; ads and limits follow it
    final mode = switch (progress.themeCode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return MaterialApp.router(
      routerConfig: _router,
      onGenerateTitle: (ctx) => ctx.tr('appName'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light),
      darkTheme: AppTheme.build(Brightness.dark),
      themeMode: mode,
      locale: progress.localeCode == 'system'
          ? null
          : Locale(progress.localeCode),
      supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // The banner is NOT here: in 1.0.1 it sat in a Column under the whole
      // routed subtree, i.e. below/behind the bottom navigation bar. It now
      // lives in the shell Scaffold's bottomNavigationBar, directly above
      // the NavigationBar (see _ShellState.build), so it can never cover
      // the tab buttons or a screen's own bottom actions.
      builder: (context, child) => _FirstRunGate(child: child!),
    );
  }
}

/// Routes a first-time user through onboarding and the disclaimer once.
class _FirstRunGate extends ConsumerWidget {
  const _FirstRunGate({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The builder context sits above the Router, so
      // GoRouter.of(context) throws here; use the instance.
      final router = _router;
      final loc = router.routeInformationProvider.value.uri.path;
      if (!progress.onboarded && loc != '/onboarding') {
        router.go('/onboarding');
      } else if (progress.onboarded &&
          !progress.disclaimerAccepted &&
          loc != '/disclaimer' &&
          loc != '/onboarding') {
        router.go('/disclaimer');
      }
    });
    return child;
  }
}

class _Shell extends ConsumerStatefulWidget {
  const _Shell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<_Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<_Shell>
    with WidgetsBindingObserver {
  DateTime? _lastBack;
  bool _wasBackgrounded = false;
  StatefulNavigationShell get shell => widget.shell;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Preload app-open so a return from background can show it; it is
    // never shown on cold start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FullScreenAds.preloadAppOpen(pro: ref.read(billingProvider).pro);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasBackgrounded = true;
    } else if (state == AppLifecycleState.resumed && _wasBackgrounded) {
      _wasBackgrounded = false;
      final progress = ref.read(progressProvider);
      if (progress.onboarded && progress.disclaimerAccepted) {
        FullScreenAds.maybeShowAppOpen(pro: ref.read(billingProvider).pro);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (shell.currentIndex != 0) {
          shell.goBranch(0);
          return;
        }
        final now = clock.now();
        if (_lastBack != null &&
            now.difference(_lastBack!) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBack = now;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text(context.tr('pressBackAgain')),
          ),
        );
      },
      child: Scaffold(
        body: shell,
        // Banner directly ABOVE the navigation bar, inside the Scaffold's
        // bottom area: the body shrinks for it, the tab buttons stay fully
        // visible and tappable, and nothing overlaps. No ad on the way in:
        // it waits until onboarding + disclaimer are done, and BannerAdBar
        // itself collapses to nothing until an ad has actually loaded (and
        // for Pro), so the Column adds no empty strip.
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (ref.watch(progressProvider).onboarded &&
                ref.watch(progressProvider).disclaimerAccepted)
              const BannerAdBar(),
            NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) =>
              shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: context.tr('tabHome'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.school_outlined),
              selectedIcon: const Icon(Icons.school),
              label: context.tr('tabPractice'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.timer_outlined),
              selectedIcon: const Icon(Icons.timer),
              label: context.tr('tabExam'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.replay_outlined),
              selectedIcon: const Icon(Icons.replay),
              label: context.tr('tabReview'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings),
              label: context.tr('tabSettings'),
            ),
            ],
            ),
          ],
        ),
      ),
    );
  }
}
