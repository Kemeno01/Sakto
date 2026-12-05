part of 'main.dart';

const kWr = Color(0xFFC2410C);

bool get isDark => app.dark;
Color get kPr => isDark ? const Color(0xFF4B2896) : const Color(0xFF7B4DEB);
Color get kPrText => isDark ? const Color(0xFFB794FF) : const Color(0xFF7B4DEB);
Color get kGreen => isDark ? const Color(0xFF4ADE80) : const Color(0xFF14683A);
Color get kLil => isDark ? const Color(0xFF6B42C2) : const Color(0xFF9B6BFF);
Color get kInk => isDark ? const Color(0xFFEDEAF6) : const Color(0xFF1B1630);
Color get kMut => isDark ? const Color(0xFFA8A2BD) : const Color(0xFF6B6580);
Color get kBg => isDark ? const Color(0xFF110F18) : const Color(0xFFF6F5F9);
Color get kLn => isDark ? const Color(0xFF2B2738) : const Color(0xFFEEECF3);
Color get kCard => isDark ? const Color(0xFF1C1927) : Colors.white;
Color get kSel => isDark ? const Color(0xFF2F2650) : const Color(0xFFF4F0FF);
Color get kDeep => isDark ? const Color(0xFF2A2340) : const Color(0xFF1B1630);
const kW18 = Color(0x2EFFFFFF), kW35 = Color(0x59FFFFFF);
const w6 = FontWeight.w600, w7 = FontWeight.w700;
const kMonths = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const kWd = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

const List<List<Color>> kPal = [
  [Color(0xFFEDE4FF), Color(0xFF5B2FD0)], [Color(0xFFDDF3E6), Color(0xFF14683A)],
  [Color(0xFFFFE6D6), Color(0xFFA04100)], [Color(0xFFDCEBFF), Color(0xFF0B57B5)],
  [Color(0xFFFFF3C9), Color(0xFF7A5A00)], [Color(0xFFFFE0F0), Color(0xFFA0155F)],
  [Color(0xFFE3E8FF), Color(0xFF2F3FA8)], [Color(0xFFD9F5F2), Color(0xFF0B6B63)],
];

String fmt(double n) {
  final s = n.abs().toStringAsFixed(2).split('.');
  final w = s[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  return '${n < 0 ? '−' : ''}₱$w.${s[1]}';
}
String fmtMask(double n) => app.hideAmounts ? '₱••••' : fmt(n);
IconData walletIcon(String w) => switch (w) {
  'GCash' => Icons.smartphone_rounded,
  'Maya' => Icons.account_balance_wallet_outlined,
  'Bank' => Icons.account_balance_outlined,
  _ => Icons.payments_outlined,
};
String numStr(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
String two(int n) => n.toString().padLeft(2, '0');
String dkey(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
DateTime toD(String k) => DateTime.parse(k);
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
String addD(String k, int n) => dkey(addDays(toD(k), n));
int spanDays(String a, String b) => (toD(b).difference(toD(a)).inHours / 24).round() + 1;
String m3(DateTime d) => kMonths[d.month - 1].substring(0, 3);
String dayLabel(String k) { final d = toD(k); return '${kWd[d.weekday % 7]}, ${m3(d)} ${d.day}'; }
String rangeLabel(String a, String b) => '${m3(toD(a))} ${toD(a).day} – ${m3(toD(b))} ${toD(b).day}, ${toD(b).year}';

void toast(String m, {String? actionLabel, VoidCallback? onAction}) {
  _activeTopBannerDismiss?.call();
  final o = navKey.currentState?.overlay;
  if (o == null) return;
  late OverlayEntry e;
  final key = GlobalKey<_ToastBannerState>();
  Timer? timer;
  var removed = false;
  late final VoidCallback dismiss;
  void removeNow() {
    if (!removed) {
      removed = true;
      timer?.cancel();
      if (_activeTopBannerDismiss == dismiss) _activeTopBannerDismiss = null;
      e.remove();
    }
  }
  dismiss = () {
    if (removed) return;
    timer?.cancel();
    final st = key.currentState;
    if (st != null) {
      st.hide(removeNow);
    } else {
      removeNow();
    }
  };
  _activeTopBannerDismiss = dismiss;
  final hasAction = actionLabel != null && onAction != null;
  e = OverlayEntry(
      builder: (ctx) => Positioned(
          top: MediaQuery.of(ctx).padding.top + 8,
          left: 16,
          right: 16,
          child: _ToastBanner(
              key: key,
              message: m,
              actionLabel: hasAction ? actionLabel : null,
              onDismiss: removeNow,
              onAction: hasAction
                  ? () {
                      removeNow();
                      onAction();
                    }
                  : null)));
  o.insert(e);
  timer = Timer(Duration(milliseconds: hasAction ? 3600 : 2200), dismiss);
}

class _ToastBanner extends StatefulWidget {
  final String message;
  final String? actionLabel;
  final VoidCallback onDismiss;
  final VoidCallback? onAction;
  const _ToastBanner({super.key, required this.message, this.actionLabel, required this.onDismiss, this.onAction});
  @override
  State<_ToastBanner> createState() => _ToastBannerState();
}

class _ToastBannerState extends State<_ToastBanner> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 400), reverseDuration: const Duration(milliseconds: 240))..forward();
  late final _fade = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic, reverseCurve: Curves.easeIn);
  late final _slide = Tween(begin: const Offset(0, -1.2), end: Offset.zero).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack, reverseCurve: Curves.easeInCubic));

  void hide(VoidCallback onDone) {
    if (!mounted) {
      onDone();
      return;
    }
    _c.reverse().whenComplete(onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasAction = widget.actionLabel != null && widget.onAction != null;
    final dark = isDark;
    final low = widget.message.toLowerCase();
    final Color dotCol = (low.contains('deleted') || low.contains('erased') || low.contains('offline') || low.contains('fail') || low.contains('over'))
        ? kWr
        : (low.contains('saved') || low.contains('synced') || low.contains('settled') || low.contains('logged') || low.contains('updated'))
            ? kGreen
            : kPrText;
    final card = Material(
        color: Colors.transparent,
        child: Container(
            padding: EdgeInsets.fromLTRB(14, hasAction ? 6 : 11, hasAction ? 8 : 14, hasAction ? 6 : 11),
            decoration: BoxDecoration(
              color: dark ? kCard : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: dark ? Colors.white.withValues(alpha: 0.12) : kLn, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.36 : 0.11),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: dotCol, shape: BoxShape.circle)),
              const SizedBox(width: 10),
              Flexible(child: Text(widget.message, style: ts(12, w: w6, c: kInk), overflow: TextOverflow.ellipsis)),
              if (hasAction) ...[
                const SizedBox(width: 10),
                TextButton(
                    onPressed: widget.onAction,
                    style: TextButton.styleFrom(
                        backgroundColor: kSel,
                        foregroundColor: kPrText,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: Size.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    child: Text(widget.actionLabel!, style: ts(12, w: w7, c: kPrText))),
              ],
            ])));
    final anim = FadeTransition(
        opacity: _fade,
        child: SlideTransition(
            position: _slide,
            child: Dismissible(
                key: ValueKey('toast-${widget.message}'),
                direction: DismissDirection.up,
                onDismissed: (_) => widget.onDismiss(),
                child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 400), child: card)))));
    return hasAction ? anim : IgnorePointer(child: anim);
  }
}

VoidCallback? _activeTopBannerDismiss;

/// iOS / Dynamic-Island style top drop-down banner that glides smoothly down
/// from the top edge (under the bell) and slides cleanly back up on dismiss.
void showTopBanner({
  required String title,
  required String subtitle,
  required Color accent,
  required IconData icon,
  double? progressRatio,
  VoidCallback? onTap,
}) {
  _activeTopBannerDismiss?.call();
  final o = navKey.currentState?.overlay;
  if (o == null) return;
  late OverlayEntry entry;
  final key = GlobalKey<_TopBannerState>();
  Timer? timer;
  var removed = false;
  late final VoidCallback dismiss;

  void removeNow() {
    if (!removed) {
      removed = true;
      timer?.cancel();
      if (_activeTopBannerDismiss == dismiss) _activeTopBannerDismiss = null;
      entry.remove();
    }
  }

  dismiss = () {
    if (removed) return;
    timer?.cancel();
    final st = key.currentState;
    if (st != null) {
      st.hide(removeNow);
    } else {
      removeNow();
    }
  };

  _activeTopBannerDismiss = dismiss;
  entry = OverlayEntry(
      builder: (ctx) => Positioned(
          top: MediaQuery.of(ctx).padding.top + 8,
          left: 16,
          right: 16,
          child: _TopBanner(
              key: key,
              title: title,
              subtitle: subtitle,
              accent: accent,
              icon: icon,
              progressRatio: progressRatio,
              onDismiss: removeNow,
              onTap: onTap == null
                  ? dismiss
                  : () {
                      dismiss();
                      onTap();
                    })));
  o.insert(entry);
  timer = Timer(const Duration(milliseconds: 3400), dismiss);
}

class _TopBanner extends StatefulWidget {
  final String title, subtitle;
  final Color accent;
  final IconData icon;
  final double? progressRatio;
  final VoidCallback onDismiss;
  final VoidCallback onTap;
  const _TopBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.icon,
    this.progressRatio,
    required this.onDismiss,
    required this.onTap,
  });
  @override
  State<_TopBanner> createState() => _TopBannerState();
}

class _TopBannerState extends State<_TopBanner> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 440),
    reverseDuration: const Duration(milliseconds: 280),
  )..forward();

  void hide(VoidCallback onDone) {
    if (!mounted) {
      onDone();
      return;
    }
    _c.reverse().whenComplete(onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slideCurve = CurvedAnimation(parent: _c, curve: Curves.easeOutBack, reverseCurve: Curves.easeInCubic);
    final fadeCurve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic, reverseCurve: Curves.easeIn);
    final dark = isDark;
    final bg = dark ? kCard : Colors.white;
    final fg = kInk;
    final sub = kMut;
    final borderCol = dark ? Colors.white.withValues(alpha: 0.12) : kLn;
    final trackCol = dark ? Colors.white.withValues(alpha: 0.10) : kLn;
    final accentCol = (!dark && widget.accent == const Color(0xFF4ADE80))
        ? const Color(0xFF14683A)
        : (!dark && widget.accent == const Color(0xFFFFC20E))
            ? const Color(0xFFD97706)
            : (!dark && widget.accent == const Color(0xFFFF6B57))
                ? kWr
                : widget.accent;
    return FadeTransition(
        opacity: fadeCurve,
        child: SlideTransition(
            position: Tween(begin: const Offset(0, -1.25), end: Offset.zero).animate(slideCurve),
            child: ScaleTransition(
                scale: Tween(begin: 0.86, end: 1.0).animate(slideCurve),
                alignment: Alignment.topCenter,
                child: Dismissible(
                    key: ValueKey('top-banner-${widget.title}'),
                    direction: DismissDirection.up,
                    onDismissed: (_) => widget.onDismiss(),
                    child: Center(
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 400),
                            child: ScaleTap(
                                scale: 0.97,
                                haptic: true,
                                onTap: widget.onTap,
                                child: Material(
                                    color: Colors.transparent,
                                    child: Container(
                                        padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
                                        decoration: BoxDecoration(
                                          color: bg,
                                          borderRadius: BorderRadius.circular(20),
                                          border: Border.all(color: borderCol, width: 1),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: dark ? 0.40 : 0.12),
                                              blurRadius: 22,
                                              offset: const Offset(0, 8),
                                            ),
                                          ],
                                        ),
                                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                                          Row(children: [
                                            Container(
                                                width: 34,
                                                height: 34,
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  color: accentCol.withValues(alpha: dark ? 0.18 : 0.12),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(widget.icon, size: 17, color: accentCol)),
                                            const SizedBox(width: 11),
                                            Expanded(
                                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                                  Text(widget.title, style: ts(13, w: w7, c: fg, tabular: true), maxLines: 1, overflow: TextOverflow.ellipsis),
                                                  Text(widget.subtitle, style: ts(11, c: sub, tabular: true), maxLines: 1, overflow: TextOverflow.ellipsis),
                                                ])),
                                            const SizedBox(width: 8),
                                            Icon(Icons.chevron_right_rounded, size: 18, color: sub),
                                          ]),
                                          if (widget.progressRatio != null) ...[
                                            const SizedBox(height: 8),
                                            ClipRRect(
                                                borderRadius: BorderRadius.circular(99),
                                                child: SizedBox(
                                                    height: 4,
                                                    child: Stack(fit: StackFit.expand, children: [
                                                      ColoredBox(color: trackCol),
                                                      Align(
                                                          alignment: Alignment.centerLeft,
                                                          child: TweenAnimationBuilder<double>(
                                                              tween: Tween(begin: 0.0, end: widget.progressRatio!.clamp(0.0, 1.0)),
                                                              duration: const Duration(milliseconds: 620),
                                                              curve: Curves.easeOutCubic,
                                                              builder: (_, v, _) => FractionallySizedBox(
                                                                  widthFactor: v,
                                                                  heightFactor: 1.0,
                                                                  child: DecoratedBox(decoration: BoxDecoration(color: accentCol, borderRadius: BorderRadius.circular(99)))))),
                                                    ]))),
                                          ],
                                        ]))))))))));
  }
}

TextStyle ts(double s, {FontWeight w = FontWeight.w400, Color? c, double? ls, bool tabular = false}) => TextStyle(
    fontSize: s,
    fontWeight: w,
    color: c ?? kInk,
    letterSpacing: ls,
    fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null);
Widget gap(double h) => SizedBox(height: h);

class ScaleTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;
  final BorderRadius? borderRadius;
  const ScaleTap({super.key, required this.child, this.onTap, this.scale = 0.97, this.haptic = false, this.borderRadius});
  @override
  State<ScaleTap> createState() => _ScaleTapState();
}

class _ScaleTapState extends State<ScaleTap> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _down = false),
      onTapCancel: widget.onTap == null ? null : () => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      child: AnimatedScale(
          scale: _down ? widget.scale : 1.0,
          duration: Duration(milliseconds: _down ? 90 : 180),
          curve: _down ? Curves.easeOut : Curves.easeOutBack,
          child: widget.child));
}

class MoneyText extends StatelessWidget {
  final double value;
  final TextStyle style;
  final bool masked;
  final String prefix;
  final TextOverflow? overflow;
  final int? maxLines;
  const MoneyText(this.value, {super.key, required this.style, this.masked = false, this.prefix = '', this.overflow, this.maxLines});

  @override
  Widget build(BuildContext context) {
    final tabStyle = style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(anim), child: child)),
        child: masked
            ? Text('₱••••', key: const ValueKey('masked'), style: tabStyle, overflow: overflow, maxLines: maxLines)
            : TweenAnimationBuilder<double>(
                key: const ValueKey('value'),
                tween: Tween<double>(end: value),
                duration: const Duration(milliseconds: 560),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => Text(
                    '$prefix${fmt(v)}',
                    style: tabStyle,
                    overflow: overflow,
                    maxLines: maxLines)));
  }
}

Widget slideReveal(bool open, Widget child) => TweenAnimationBuilder<double>(
    tween: Tween(end: open ? 1.0 : 0.0),
    duration: const Duration(milliseconds: 440),
    curve: Curves.easeOutCubic,
    builder: (_, t, c) => t == 0 ? const SizedBox(width: double.infinity) : ClipRect(child: Align(alignment: Alignment.topCenter, heightFactor: t, child: Opacity(opacity: t, child: c))),
    child: child);

class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final int delayMs;
  final int durationMs;
  final double offsetY;
  final double offsetX;
  final double startScale;
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.durationMs = 540,
    this.offsetY = 26,
    this.offsetX = 0,
    this.startScale = 0.975,
  });

  @override
  Widget build(BuildContext context) {
    final total = delayMs + durationMs;
    final start = total == 0 ? 0.0 : (delayMs / total).clamp(0.0, 0.85);
    return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: Duration(milliseconds: total),
        curve: Interval(start, 1.0, curve: Curves.easeOutCubic),
        builder: (_, t, c) => Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.translate(
                offset: Offset(offsetX * (1.0 - t), offsetY * (1.0 - t)),
                child: Transform.scale(scale: startScale + (1.0 - startScale) * t, child: c))),
        child: child);
  }
}

class SlidingSegment<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;
  final Color? trackColor;
  final Color Function(T)? thumbColor;
  final Color Function(T)? activeTextColor;
  final double height;
  final double radius;
  final double fontSize;
  const SlidingSegment({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.trackColor,
    this.thumbColor,
    this.activeTextColor,
    this.height = 38,
    this.radius = 18,
    this.fontSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    final idx = math.max(0, items.indexWhere((e) => e.$1 == value));
    final n = items.length;
    final alignX = n <= 1 ? 0.0 : -1.0 + (2.0 * idx / (n - 1));
    final thumb = thumbColor?.call(value) ?? kCard;
    return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: trackColor ?? kLn, borderRadius: BorderRadius.circular(radius + 4)),
        child: SizedBox(
            height: height,
            child: Stack(children: [
              AnimatedAlign(
                  alignment: Alignment(alignX, 0),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: FractionallySizedBox(
                      widthFactor: 1 / n,
                      heightFactor: 1,
                      child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          decoration: BoxDecoration(
                            color: thumb,
                            borderRadius: BorderRadius.circular(radius),
                            boxShadow: !isDark && thumb == kCard
                                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 8, offset: const Offset(0, 2))]
                                : null,
                          )))),
              Row(children: [
                for (final item in items)
                  Expanded(
                      child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onChanged(item.$1);
                          },
                          child: Center(
                              child: AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 200),
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: fontSize,
                                    fontWeight: item.$1 == value ? w7 : w6,
                                    color: item.$1 == value ? (activeTextColor?.call(item.$1) ?? kInk) : kMut,
                                  ),
                                  child: Text(item.$2, overflow: TextOverflow.ellipsis))))),
              ]),
            ])));
  }
}

void celebrate() {
  final o = navKey.currentState?.overlay;
  if (o == null) return;
  late OverlayEntry entry;
  var removed = false;
  void done() {
    if (!removed) {
      removed = true;
      entry.remove();
    }
  }
  entry = OverlayEntry(builder: (_) => IgnorePointer(child: _CelebrateBurst(onDone: done)));
  o.insert(entry);
}

class _CelebrateBurst extends StatefulWidget {
  final VoidCallback onDone;
  const _CelebrateBurst({required this.onDone});
  @override
  State<_CelebrateBurst> createState() => _CelebrateBurstState();
}

class _CelebrateBurstState extends State<_CelebrateBurst> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    })
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _c,
      builder: (_, _) => CustomPaint(
          size: MediaQuery.of(context).size,
          painter: _BurstPainter(Curves.easeOutCubic.transform(_c.value))));
}

class _BurstPainter extends CustomPainter {
  final double t;
  _BurstPainter(this.t);
  static const _cols = [Color(0xFF7B4DEB), Color(0xFF4ADE80), Color(0xFFF59E0B), Color(0xFF9B6BFF), Color(0xFF38BDF8)];

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.5, size.height * 0.34);
    final opacity = (1.0 - math.pow(t, 2.2)).clamp(0.0, 1.0);
    for (var i = 0; i < 20; i++) {
      final angle = (i / 20) * math.pi * 2 + (i.isEven ? 0.14 : -0.08);
      final dist = (55 + (i % 4) * 32) * t;
      final dx = math.cos(angle) * dist;
      final dy = math.sin(angle) * dist + 70 * t * t;
      final p = Paint()..color = _cols[i % _cols.length].withValues(alpha: opacity);
      canvas.save();
      canvas.translate(origin.dx + dx, origin.dy + dy);
      canvas.rotate(angle + t * 3.5);
      final w = 7.0 * (1.0 - t * 0.35);
      final h = (i.isEven ? 4.0 : 7.0) * (1.0 - t * 0.35);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w, height: h), const Radius.circular(2)), p);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter oldDelegate) => oldDelegate.t != t;
}

Route<T> fadeSlideRoute<T>(Widget page) => PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 460),
    reverseTransitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return FadeTransition(
          opacity: curved,
          child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(curved),
              child: child));
    });

Future<T?> showAnimDialog<T>({required BuildContext context, required WidgetBuilder builder}) => showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (ctx, _, _) => builder(ctx),
    transitionBuilder: (_, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack, reverseCurve: Curves.easeInCubic);
      final fade = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeIn);
      return FadeTransition(
          opacity: fade,
          child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(fade),
              child: ScaleTransition(scale: Tween(begin: 0.90, end: 1.0).animate(curved), child: child)));
    });

Widget cardBox(Widget child, {EdgeInsets p = const EdgeInsets.all(14), EdgeInsets m = EdgeInsets.zero, Color? color, double r = 16, Border? border, bool flat = false}) {
  final bg = color ?? kCard;
  final useShadow = !flat && !isDark && bg == kCard;
  return Container(
      margin: m,
      padding: p,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(r),
        border: border ?? Border.all(color: kLn, width: 1),
        boxShadow: useShadow ? [BoxShadow(color: const Color(0xFF1B1630).withValues(alpha: 0.035), blurRadius: 14, offset: const Offset(0, 4))] : null,
      ),
      child: child);
}

Widget progress(int pct, {Color track = kW35, Color fill = Colors.white}) => ClipRRect(
    borderRadius: BorderRadius.circular(999),
    child: SizedBox(height: 7, child: Stack(fit: StackFit.expand, children: [
      ColoredBox(color: track),
      Align(
          alignment: Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
              duration: const Duration(milliseconds: 560),
              curve: Curves.easeOutCubic,
              widthFactor: (pct / 100).clamp(0.0, 1.0),
              heightFactor: 1.0,
              child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(999))))),
    ])));

Widget bigBtn(String t, VoidCallback f, {bool white = false, Color? bg}) => ScaleTap(
    scale: 0.975,
    haptic: true,
    onTap: f,
    child: Container(
        width: double.infinity,
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg ?? (white ? kCard : kPr),
          borderRadius: BorderRadius.circular(16),
          border: white ? Border.all(color: kLn) : null,
          boxShadow: white ? null : [BoxShadow(color: kPr.withValues(alpha: isDark ? 0.28 : 0.22), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: Text(t, style: ts(15, w: w6, c: white ? kInk : Colors.white))));

InputDecoration deco(String hint) => InputDecoration(
    hintText: hint, filled: true, fillColor: kLn, counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none));

class TagChip extends StatelessWidget {
  final String b;
  const TagChip(this.b, {super.key});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: kBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: kLn, width: 1),
      ),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(text: '#', style: ts(10, w: w7, c: kMut)),
          TextSpan(text: ' $b', style: ts(11, w: w6, c: kInk)),
        ]),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ));
}

Widget dotAv(String p, double z, {bool border = true}) {
  final bytes = app.personPhotoBytes(p);
  final netUrl = (p == 'Me' && bytes == null) ? app.avatarUrl : null;
  final placeholder = Icon(Icons.person_rounded, size: z * 0.58, color: kMut);
  Widget child;
  if (bytes != null) {
    child = Image.memory(bytes, width: z, height: z, fit: BoxFit.cover, gaplessPlayback: true);
  } else if (netUrl != null) {
    child = Image.network(netUrl, width: z, height: z, fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder);
  } else {
    child = placeholder;
  }
  return Container(
      width: z,
      height: z,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? const Color(0xFF2B2738) : const Color(0xFFE9E7F0),
        border: border ? Border.all(color: kCard, width: 1.5) : null,
      ),
      child: child);
}

Widget avStack(List<String> ps, double z) {
  final l = ps.take(4).toList();
  if (l.isEmpty) return const SizedBox.shrink();
  return SizedBox(width: z + (l.length - 1) * z * 0.7, height: z, child: Stack(children: [for (var k = 0; k < l.length; k++) Positioned(left: k * z * 0.7, child: dotAv(l[k], z))]));
}

class QtyStepper extends StatelessWidget {
  final int q; final ValueChanged<int> onChanged;
  const QtyStepper(this.q, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) {
    Widget b(String t, Color bg, VoidCallback f) => ScaleTap(
        scale: 0.84,
        haptic: true,
        onTap: f,
        child: Container(width: 28, height: 28, alignment: Alignment.center, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)), child: Text(t, style: ts(15, w: w7, c: Colors.white))));
    return Row(mainAxisSize: MainAxisSize.min, children: [
      b('−', const Color(0xFF575757), () => onChanged(math.max(1, q - 1))),
      SizedBox(
          width: 38,
          child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(scale: Tween(begin: 0.78, end: 1.0).animate(anim), child: child)),
              child: Text('$q', key: ValueKey(q), textAlign: TextAlign.center, style: ts(14, w: w7, tabular: true)))),
      b('+', kPr, () => onChanged(q + 1)),
    ]);
  }
}

class NumField extends StatefulWidget {
  final double value; final ValueChanged<double> onChanged;
  const NumField({super.key, required this.value, required this.onChanged});
  @override
  State<NumField> createState() => _NumFieldState();
}
class _NumFieldState extends State<NumField> {
  late final c = TextEditingController(text: widget.value == 0 ? '' : numStr(widget.value));
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => TextField(
      controller: c, keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(hintText: '0', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
      onChanged: (v) => widget.onChanged(math.max(0.0, double.tryParse(v) ?? 0.0)));
}

Future<T?> showSheet<T>(BuildContext c, Widget child) => showModalBottomSheet<T>(
    context: c,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: kCard,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 480),
      reverseDuration: Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 44, height: 4, margin: const EdgeInsets.only(bottom: 14), decoration: BoxDecoration(color: const Color(0xFFD9D5E6), borderRadius: BorderRadius.circular(2)))),
              FadeSlideIn(delayMs: 90, durationMs: 480, offsetY: 28, startScale: 0.98, child: child),
            ]))));

Widget closeBtn(BuildContext c) => InkWell(onTap: () => Navigator.pop(c), borderRadius: BorderRadius.circular(20),
    child: Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(color: kLn, shape: BoxShape.circle), child: const Icon(Icons.close, size: 18)));

Widget label(String t) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Text(t, style: ts(11, w: w6)));

Widget segBar(List<MapEntry<Color, double>> parts) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: SizedBox(height: 6, child: Row(children: [
      for (final p in parts) Expanded(flex: math.max(1, (p.value * 100).round()), child: Container(margin: const EdgeInsets.only(right: 2), color: p.key)),
    ])));

Widget titleRow(String t, VoidCallback onBack, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Flexible(child: InkWell(onTap: onBack, child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('← $t', style: ts(20, w: w6), overflow: TextOverflow.ellipsis)))),
      ?trailing,
    ]));

Widget softBtn(String t, VoidCallback f) => OutlinedButton(
    onPressed: f,
    style: OutlinedButton.styleFrom(backgroundColor: kCard, foregroundColor: kMut, side: BorderSide(color: kLn), minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    child: Text(t, style: ts(11, w: w6, c: kMut)));

Widget walletPicker(String selected, ValueChanged<String> onSelect) => Row(children: [
  for (var i = 0; i < kWallets.length; i++) ...[
    if (i > 0) const SizedBox(width: 6),
    Expanded(
        child: ScaleTap(
            scale: 0.95,
            onTap: () {
              HapticFeedback.lightImpact();
              onSelect(kWallets[i]);
            },
            child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: selected == kWallets[i] ? kInk : kBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: selected == kWallets[i] ? kInk : kLn),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(walletIcon(kWallets[i]), size: 15, color: selected == kWallets[i] ? kCard : kMut),
                  const SizedBox(height: 2),
                  Text(kWallets[i], style: ts(10, w: selected == kWallets[i] ? w7 : FontWeight.w500, c: selected == kWallets[i] ? kCard : kInk)),
                ])))),
  ],
]);
