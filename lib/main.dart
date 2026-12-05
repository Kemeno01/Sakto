import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'ai_config.dart';
import 'supabase_config.dart';

part 'theme.dart';
part 'models.dart';
part 'storage.dart';
part 'notifications.dart';
part 'app_state.dart';
part 'auth.dart';
part 'drawer.dart';
part 'home_tab.dart';
part 'lists_tab.dart';
part 'split_tab.dart';
part 'analytics_tab.dart';
part 'scanner.dart';
part 'splash.dart';

bool launchWithSplash = false;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initNotifications();
  await app.load();
  await initAuth();
  launchWithSplash = true;
  runApp(const SpentApp());
}

final shellKey = GlobalKey<ScaffoldState>();

class SpentApp extends StatefulWidget {
  final bool? showSplash;
  const SpentApp({super.key, this.showSplash});
  @override
  State<SpentApp> createState() => _SpentAppState();
}

class _SpentAppState extends State<SpentApp> with WidgetsBindingObserver {
  late bool _splashVisible = widget.showSplash ?? launchWithSplash;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheImage(const AssetImage('assets/icon/sakto_logo_transparent.png'), context);
      precacheImage(const AssetImage('assets/icon/sakto_gold_wordmark.png'), context);
    }
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      app.checkRollover();
      app.retryPendingCloudSync();
    }
  }
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: app,
      builder: (_, _) {
        final br = isDark ? Brightness.dark : Brightness.light;
        final base = ThemeData(useMaterial3: true, brightness: br, fontFamily: 'Poppins');
        return MaterialApp(
            title: 'Sakto', debugShowCheckedModeBanner: false, navigatorKey: navKey,
            theme: base.copyWith(
                colorScheme: ColorScheme.fromSeed(seedColor: kPr, brightness: br),
                scaffoldBackgroundColor: kBg,
                popupMenuTheme: PopupMenuThemeData(color: kCard),
                dialogTheme: DialogThemeData(backgroundColor: kCard),
                bottomSheetTheme: BottomSheetThemeData(backgroundColor: kCard)),
            home: const AuthGate(),
            builder: (context, child) => AuthRevealHost(
                child: Stack(children: [
                  ?child,
                  if (_splashVisible)
                    SaktoSplashOverlay(onFinished: () {
                      if (mounted) setState(() => _splashVisible = false);
                    }),
                ])));
      });
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  DateTime? _lastBack;
  int _prevTab = 0;
  bool _addOpen = false;
  int _plusPulse = 0;
  late final bool _shellWave = consumeShellWave();
  int _homeBounce = 0;
  int _listsWiggle = 0;
  double _splitTurns = 0.0;
  double _analyticsTurns = 0.0;

  void _onBackPressed() {
    if (shellKey.currentState?.isDrawerOpen == true) {
      shellKey.currentState?.closeDrawer();
      return;
    }
    if (app.tab == 2 && app.splitTag != null) {
      app.backToTags();
      return;
    }
    if (app.tab != 0) {
      app.go(0);
      return;
    }
    final now = DateTime.now();
    if (_lastBack == null || now.difference(_lastBack!) > const Duration(seconds: 2)) {
      _lastBack = now;
      toast('Press back again to exit');
      return;
    }
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: app,
      builder: (c, _) {
        shellCtx = c;
        final dir = app.tab >= _prevTab ? 1.0 : -1.0;
        if (app.tab != _prevTab) {
          switch (app.tab) {
            case 0: _homeBounce++; break;
            case 1: _listsWiggle++; break;
            case 2: _splitTurns += 1.0; break;
            case 3: _analyticsTurns += 1.0; break;
          }
        }
        _prevTab = app.tab;
        const pages = [HomePage(), ListsPage(), SplitPage(), StatsPage()];
        Widget nav(int i, IconData ic, IconData activeIc, String t) {
          final on = app.tab == i;
          Widget iconW = Icon(on ? activeIc : ic, size: 21, color: on ? kPrText : kMut);
          if (i == 0) {
            iconW = TweenAnimationBuilder<double>(
                key: ValueKey('nav-home-$_homeBounce'),
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 440),
                curve: Curves.easeOutCubic,
                builder: (_, p, child) {
                  if (_homeBounce == 0) return child!;
                  final hop = -math.sin(p * math.pi) * 6.5;
                  final sc = 1.0 + math.sin(p * math.pi) * 0.22;
                  return Transform.translate(offset: Offset(0, hop), child: Transform.scale(scale: sc, child: child));
                },
                child: iconW);
          } else if (i == 1) {
            iconW = TweenAnimationBuilder<double>(
                key: ValueKey('nav-lists-$_listsWiggle'),
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 440),
                curve: Curves.easeOutCubic,
                builder: (_, p, child) {
                  if (_listsWiggle == 0) return child!;
                  final damp = 1.0 - p;
                  final ang = math.sin(p * math.pi * 3) * 0.26 * damp;
                  final dx = math.sin(p * math.pi * 2) * 2.5 * damp;
                  return Transform.translate(offset: Offset(dx, 0), child: Transform.rotate(angle: ang, child: child));
                },
                child: iconW);
          } else if (i == 2) {
            iconW = AnimatedRotation(
                turns: _splitTurns,
                duration: const Duration(milliseconds: 560),
                curve: Curves.easeOutBack,
                child: iconW);
          } else if (i == 3) {
            iconW = AnimatedRotation(
                turns: _analyticsTurns,
                duration: const Duration(milliseconds: 560),
                curve: Curves.easeOutBack,
                child: iconW);
          }
          return Expanded(
              child: ScaleTap(
                  scale: 0.90,
                  haptic: true,
                  onTap: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    if (app.tab == i) {
                      setState(() {
                        switch (i) {
                          case 0: _homeBounce++; break;
                          case 1: _listsWiggle++; break;
                          case 2: _splitTurns += 1.0; break;
                          case 3: _analyticsTurns += 1.0; break;
                        }
                      });
                    }
                    app.go(i);
                  },
                  child: Container(
                      color: Colors.transparent,
                      alignment: Alignment.center,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        AnimatedScale(
                            scale: on ? 1.14 : 1.0,
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutBack,
                            child: iconW),
                        const SizedBox(height: 2),
                        AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 220),
                            style: TextStyle(fontFamily: 'Poppins', fontSize: 10, fontWeight: on ? w7 : FontWeight.w500, color: on ? kPrText : kMut),
                            child: Text(t)),
                      ]))));
        }
        return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _onBackPressed();
            },
            child: Scaffold(
                key: shellKey,
                drawer: const ProfileDrawer(),
                body: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, anim) {
                      final isNew = child.key == ValueKey(app.tab);
                      final begin = Offset(isNew ? dir * 0.08 : -dir * 0.05, 0);
                      return FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                              position: Tween(begin: begin, end: Offset.zero).animate(anim),
                              child: child));
                    },
                    child: KeyedSubtree(key: ValueKey(app.tab), child: pages[app.tab])),
                bottomNavigationBar: FadeSlideIn(
                    delayMs: _shellWave ? 1280 : 80,
                    durationMs: _shellWave ? 760 : 280,
                    offsetY: _shellWave ? 100 : 20,
                    startScale: 1.0,
                    child: Container(
                        decoration: BoxDecoration(
                          color: kCard,
                          border: Border(top: BorderSide(color: kLn, width: 1)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
                              blurRadius: 16,
                              offset: const Offset(0, -4),
                            ),
                          ],
                        ),
                        child: SafeArea(
                            top: false,
                            child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: SizedBox(
                                    height: 64,
                                    child: LayoutBuilder(builder: (_, box) {
                                      const centerW = 64.0;
                                      final slotW = math.max(0.0, (box.maxWidth - centerW) / 4);
                                      final pillLeft = switch (app.tab) {
                                        0 => 0.0,
                                        1 => slotW,
                                        2 => slotW * 2 + centerW,
                                        _ => slotW * 3 + centerW,
                                      };
                                      final lineW = math.min(32.0, slotW * 0.45);
                                      return Stack(clipBehavior: Clip.none, children: [
                                        // Sliding crisp top accent indicator line
                                        AnimatedPositioned(
                                            left: pillLeft + (slotW - lineW) / 2,
                                            top: 0,
                                            width: lineW,
                                            height: 3,
                                            duration: const Duration(milliseconds: 440),
                                            curve: Curves.easeOutCubic,
                                            child: Container(
                                                decoration: BoxDecoration(
                                                  color: kPrText,
                                                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(4)),
                                                ))),
                                        // Subtle sliding squircle highlight behind active tab
                                        AnimatedPositioned(
                                            left: pillLeft + 4,
                                            top: 8,
                                            bottom: 8,
                                            width: math.max(0.0, slotW - 8),
                                            duration: const Duration(milliseconds: 440),
                                            curve: Curves.easeOutCubic,
                                            child: Container(
                                                decoration: BoxDecoration(
                                                  color: kSel.withValues(alpha: isDark ? 0.65 : 0.85),
                                                  borderRadius: BorderRadius.circular(14),
                                                ))),
                                        Row(children: [
                                          nav(0, Icons.home_outlined, Icons.home_rounded, 'Home'),
                                          nav(1, Icons.format_list_bulleted_rounded, Icons.format_list_bulleted_rounded, 'Lists'),
                                          SizedBox(
                                              width: centerW,
                                              child: Center(
                                                  child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                                                    if (_plusPulse > 0)
                                                      TweenAnimationBuilder<double>(
                                                          key: ValueKey('pulse-$_plusPulse'),
                                                          tween: Tween(begin: 0.0, end: 1.0),
                                                          duration: const Duration(milliseconds: 440),
                                                          curve: Curves.easeOutCubic,
                                                          builder: (_, t, _) => IgnorePointer(
                                                              child: Transform.scale(
                                                                  scale: 1.0 + t * 0.58,
                                                                  child: Container(
                                                                      width: 46,
                                                                      height: 46,
                                                                      decoration: BoxDecoration(
                                                                        borderRadius: BorderRadius.circular(15),
                                                                        border: Border.all(color: kLil.withValues(alpha: (1.0 - t) * 0.75), width: 2.5),
                                                                      ))))),
                                                    ScaleTap(
                                                        scale: 0.84,
                                                        haptic: true,
                                                        onTap: () async {
                                                          HapticFeedback.mediumImpact();
                                                          setState(() {
                                                            _addOpen = true;
                                                            _plusPulse++;
                                                          });
                                                          await showSheet(c, const AddChoiceSheet());
                                                          if (mounted) setState(() => _addOpen = false);
                                                        },
                                                        child: AnimatedScale(
                                                            scale: _addOpen ? 1.08 : 1.0,
                                                            duration: const Duration(milliseconds: 260),
                                                            curve: Curves.easeOutBack,
                                                            child: AnimatedContainer(
                                                                duration: const Duration(milliseconds: 240),
                                                                width: 46,
                                                                height: 46,
                                                                decoration: BoxDecoration(
                                                                  gradient: LinearGradient(
                                                                    begin: Alignment.topLeft,
                                                                    end: Alignment.bottomRight,
                                                                    colors: _addOpen
                                                                        ? const [Color(0xFF5B2FD0), Color(0xFF7B4DEB)]
                                                                        : (isDark
                                                                            ? const [Color(0xFF5D34B8), Color(0xFF7B4DEB)]
                                                                            : const [Color(0xFF7B4DEB), Color(0xFF9B6BFF)]),
                                                                  ),
                                                                  borderRadius: BorderRadius.circular(_addOpen ? 23 : 15),
                                                                  boxShadow: [
                                                                    BoxShadow(
                                                                      color: kPr.withValues(alpha: _addOpen ? 0.48 : 0.30),
                                                                      blurRadius: _addOpen ? 14 : 10,
                                                                      offset: const Offset(0, 3),
                                                                    ),
                                                                  ],
                                                                ),
                                                                child: AnimatedRotation(
                                                                    turns: _addOpen ? 0.375 : 0.0,
                                                                    duration: const Duration(milliseconds: 320),
                                                                    curve: Curves.easeOutBack,
                                                                    child: const Icon(Icons.add_rounded, color: Colors.white, size: 26))))),
                                                  ]))),
                                          nav(2, Icons.donut_large_outlined, Icons.donut_large_rounded, 'Split'),
                                          nav(3, Icons.bar_chart_rounded, Icons.bar_chart_rounded, 'Analytics'),
                                        ]),
                                      ]);
                                    }))))))));
      });
}
