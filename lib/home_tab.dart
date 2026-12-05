part of 'main.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomeState();
}

class _HomeState extends State<HomePage> with SingleTickerProviderStateMixin {
  bool strip = false;
  int _bellKey = 0;
  late final bool _wave = consumeHomeWave();
  late final AnimationController _enterC = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _wave ? 2200 : 320),
  )..forward();

  @override
  void dispose() {
    _enterC.dispose();
    super.dispose();
  }

  Widget _fly(double start, double end, double dy, Widget child, {double scaleFrom = 1.0, bool solidSlide = false}) {
    final s = _wave ? start : 0.0;
    final e = _wave ? end : 1.0;
    final dist = _wave ? dy : math.min(dy * 0.14, 16.0);
    return AnimatedBuilder(
        animation: _enterC,
        builder: (_, c) {
          final raw = ((_enterC.value - s) / (e - s)).clamp(0.0, 1.0);
          final t = Curves.easeOutCubic.transform(raw);
          final op = solidSlide ? (raw > 0.001 ? (0.35 + 0.65 * t) : 0.0) : t;
          return Opacity(
              opacity: op.clamp(0.0, 1.0),
              child: Transform.translate(
                  offset: Offset(0, dist * (1.0 - t)),
                  child: scaleFrom == 1.0
                      ? c
                      : Transform.scale(scale: scaleFrom + (1.0 - scaleFrom) * t, child: c)));
        },
        child: child);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: app,
      builder: (c, _) {
        final left = app.left, warn = app.cash > 0 && left <= app.cash * 0.3, now = app.now;
        final latest = app.checked.where((i) => !app.isSplit(i.bucket) || app.owners(i).contains('Me')).toList().reversed.take(3).toList();
        final due = app.dueBills;
        return RefreshIndicator(
            color: kPr,
            onRefresh: () async {
              final res = await app.refreshFromCloud();
              if (res == 'offline') { toast('Offline'); }
              else if (res == 'cloud' || res == 'merged') { toast('Synced'); }
            },
            child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: MediaQuery.of(c).size.height),
                    child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.0, 0.32, 0.55],
                            colors: isDark
                                ? const [Color(0xFF281652), Color(0xFF42238A), Color(0xFF4B2896)]
                                : const [Color(0xFF683AE0), Color(0xFF7B4DEB), Color(0xFF8A5CF2)],
                          ),
                        ),
                        child: Column(children: [
              Padding(
                  padding: EdgeInsets.fromLTRB(18, MediaQuery.of(c).padding.top + 14, 18, 0),
                  child: Column(children: [
                    _fly(
                        0.06,
                        0.28,
                        56,
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      ScaleTap(scale: 0.92, haptic: true, onTap: () => shellKey.currentState?.openDrawer(), child: userAvatar(40)),
                      ScaleTap(
                          scale: 0.95,
                          haptic: true,
                          onTap: () => setState(() => strip = !strip),
                          child: Container(
                              height: 36,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: kW18,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                              ),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                Text('${m3(now)}. ${two(now.day)}, ${now.year}', style: ts(12, w: FontWeight.w600, c: Colors.white)),
                                const SizedBox(width: 4),
                                AnimatedRotation(
                                    turns: strip ? 0.5 : 0.0,
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    child: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 17)),
                              ]))),
                      ScaleTap(
                          scale: 0.92,
                          haptic: true,
                          onTap: () {
                            setState(() => _bellKey++);
                            budgetAlert();
                          },
                          child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: kW18,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                              ),
                              child: Stack(alignment: Alignment.center, children: [
                                TweenAnimationBuilder<double>(
                                    key: ValueKey('bell-$_bellKey-$warn'),
                                    tween: Tween(begin: 0.0, end: 1.0),
                                    duration: const Duration(milliseconds: 520),
                                    builder: (_, t, child) {
                                      final angle = (_bellKey > 0 || warn) ? math.sin(t * math.pi * 4) * (1.0 - t) * 0.34 : 0.0;
                                      return Transform.rotate(angle: angle, child: child);
                                    },
                                    child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 20)),
                                if (warn)
                                  Positioned(
                                      top: 9,
                                      right: 10,
                                      child: TweenAnimationBuilder<double>(
                                          tween: Tween(begin: 0.0, end: 1.0),
                                          duration: const Duration(milliseconds: 300),
                                          curve: Curves.easeOutBack,
                                          builder: (_, s, child) => Transform.scale(scale: s, child: child),
                                          child: Container(width: 9, height: 9, decoration: const BoxDecoration(color: Color(0xFFFF3B30), shape: BoxShape.circle)))),
                              ]))),
                    ])),
                    slideReveal(strip, Column(children: [
                      gap(14),
                      _DateCarousel(
                          now: now,
                          onSelectDay: (d) => showSheet(c, CalendarSheet(initial: dkey(d))),
                          onSeeAll: () => showSheet(c, CalendarSheet(initial: app.today))),
                      gap(6),
                      Center(
                          child: app.hasSavedActiveList
                              ? Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                                ElevatedButton.icon(
                                    onPressed: () {
                                      final ok = app.saveDay();
                                      if (ok) celebrate();
                                      toast(ok ? 'Updated today’s list' : 'Check some items first');
                                    },
                                    icon: const Icon(Icons.bookmark_added_rounded, size: 17),
                                    label: Text("Update list", style: ts(13, w: w7, c: kPr)),
                                    style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white, foregroundColor: kPr, elevation: 0,
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)))),
                                OutlinedButton.icon(
                                    onPressed: () {
                                      final res = app.saveAndStartNewList();
                                      if (res > 0) celebrate();
                                      toast(res == 1
                                          ? 'Saved! Ready for a new list'
                                          : res == 2
                                              ? 'Saved (unsettled splits kept active)'
                                              : 'Check some items first');
                                    },
                                    icon: const Icon(Icons.add_circle_outline_rounded, size: 17, color: Colors.white),
                                    label: Text('New list', style: ts(13, w: w7, c: Colors.white)),
                                    style: OutlinedButton.styleFrom(
                                        backgroundColor: kW18, foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54),
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)))),
                              ])
                              : ElevatedButton.icon(
                                  onPressed: () {
                                    final ok = app.saveDay();
                                    if (ok) celebrate();
                                    toast(ok ? 'Saved to spending history' : 'Check some items first');
                                  },
                                  icon: const Icon(Icons.bookmark_add_rounded, size: 17),
                                  label: Text(app.hist.containsKey(app.today) ? 'Save as new list' : "Save today's list", style: ts(13, w: w7, c: kPr)),
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white, foregroundColor: kPr, elevation: 0,
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))))),
                    ])),
                    gap(12),
                    _fly(
                        0.15,
                        0.38,
                        78,
                        Column(children: [
                          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text('Active total', style: ts(13, w: FontWeight.w500, c: Colors.white70)),
                            const SizedBox(width: 6),
                            ScaleTap(
                                scale: 0.88,
                                onTap: () { HapticFeedback.lightImpact(); app.toggleHideAmounts(); },
                                child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 180),
                                        child: Icon(
                                            app.hideAmounts ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                            key: ValueKey(app.hideAmounts),
                                            size: 16,
                                            color: Colors.white70)))),
                          ]),
                          MoneyText(app.total, masked: app.hideAmounts, style: ts(44, w: w7, c: Colors.white, ls: -1.4)),
                          gap(8),
                          progress(app.pct),
                          gap(6),
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Flexible(
                                child: Text(
                                    app.cash > 0
                                        ? (left >= 0 ? '${fmtMask(left)} left · ${app.pct}%' : 'Over by ${fmtMask(-left)}')
                                        : '${app.pct}% of budget',
                                    style: ts(11, w: left < 0 && app.cash > 0 ? w7 : FontWeight.w500, c: Colors.white, tabular: true),
                                    overflow: TextOverflow.ellipsis)),
                            const SizedBox(width: 8),
                            ScaleTap(
                                scale: 0.96,
                                onTap: () => showSheet(c, const CashSheet()),
                                child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    child: Text('Cash on hand ${fmtMask(app.cash)} ›', style: ts(11, w: FontWeight.w500, c: Colors.white, tabular: true)))),
                          ]),
                        ]),
                        scaleFrom: 0.94),
                  ])),
              gap(16),
              _fly(
                  0.24,
                  0.60,
                  440,
                  Container(
                      width: double.infinity,
                      constraints: BoxConstraints(minHeight: MediaQuery.of(c).size.height * 0.70),
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 114),
                      decoration: BoxDecoration(color: kBg, borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _fly(
                        0.46,
                        0.70,
                        60,
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Text('Wallets', style: ts(16, w: w7)),
                            TextButton(
                                onPressed: () => showSheet(c, const CashSheet()),
                                style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                                child: Text('Edit', style: ts(12, w: w6, c: kPrText))),
                          ]),
                          gap(6),
                          SizedBox(
                              height: 74,
                              child: ListView(scrollDirection: Axis.horizontal, children: [
                                for (var wi = 0; wi < kWallets.length; wi++)
                                  _fly(
                                      (0.48 + wi * 0.04).clamp(0.0, 0.82),
                                      (0.72 + wi * 0.04).clamp(0.1, 0.96),
                                      44,
                                      Padding(
                                          padding: const EdgeInsets.only(right: 10),
                                          child: ScaleTap(
                                              scale: 0.95,
                                              haptic: true,
                                              onTap: () => showSheet(c, CashSheet(wallet: kWallets[wi])),
                                              child: Container(
                                                  width: 120,
                                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                                  decoration: BoxDecoration(
                                                    color: kCard,
                                                    borderRadius: BorderRadius.circular(16),
                                                    border: Border.all(color: kLn),
                                                    boxShadow: isDark ? null : [BoxShadow(color: const Color(0xFF1B1630).withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 3))],
                                                  ),
                                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                                    Row(children: [
                                                      Container(
                                                          width: 22,
                                                          height: 22,
                                                          alignment: Alignment.center,
                                                          decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(7)),
                                                          child: Icon(walletIcon(kWallets[wi]), size: 13, color: kMut)),
                                                      const SizedBox(width: 6),
                                                      Text(kWallets[wi], style: ts(11, w: w6, c: kMut)),
                                                    ]),
                                                    MoneyText(
                                                        app.walletLeft(kWallets[wi]),
                                                        masked: app.hideAmounts,
                                                        style: ts(14, w: w7, c: app.walletLeft(kWallets[wi]) < 0 ? kWr : kInk),
                                                        overflow: TextOverflow.ellipsis,
                                                        maxLines: 1),
                                                  ]))))),
                              ])),
                        ])),
                    gap(18),
                    _fly(
                        0.58,
                        0.82,
                        72,
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Your Buckets', style: ts(16, w: w7)),
                          gap(10),
                          if (app.buckets.isEmpty)
                            ScaleTap(
                                scale: 0.98,
                                haptic: true,
                                onTap: () => showSheet(c, const TagsSheet()),
                                child: cardBox(Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                  Text('Create your first tag', style: ts(13, w: w6)),
                                  Icon(Icons.add_rounded, color: kPrText, size: 20),
                                ])))
                          else
                            GridView.count(
                                crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.0,
                                children: [
                                  for (var bi = 0; bi < app.buckets.length; bi++)
                                    _fly(
                                        (0.60 + math.min(bi, 4) * 0.04).clamp(0.0, 0.84),
                                        (0.84 + math.min(bi, 4) * 0.03).clamp(0.1, 0.98),
                                        52,
                                        Builder(builder: (_) {
                                      final b = app.buckets[bi];
                                      final spent = app.bt(b);
                                      final cap = app.bcash[b] ?? 0;
                                      final hasCap = cap > 0;
                                      final over = hasCap && spent > cap;
                                      final bpct = hasCap ? math.min(100, (spent / cap * 100).round()) : 0;
                                      return ScaleTap(
                                          scale: 0.96,
                                          haptic: true,
                                          onTap: () { app.sel = {b}; app.go(1); },
                                          child: cardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                            TagChip(b), const Spacer(),
                                            MoneyText(spent, masked: app.hideAmounts, style: ts(19, w: w7, c: over ? kWr : kInk, ls: -0.4), overflow: TextOverflow.ellipsis, maxLines: 1),
                                            if (hasCap) ...[
                                              Text(
                                                  over ? 'Over by ${fmtMask(spent - cap)}' : 'of ${fmtMask(cap)}',
                                                  style: ts(10, w: over ? w6 : FontWeight.w400, c: over ? kWr : kMut, tabular: true)),
                                              gap(4),
                                              progress(bpct, track: kLn, fill: over ? kWr : kPr),
                                              gap(4),
                                            ],
                                            Text('${app.bc(b)} items${app.isSplit(b) ? ' · Shared' : ''}', style: ts(10, c: kMut)),
                                            if (app.isSplit(b)) ...[
                                              gap(4),
                                              InkWell(
                                                  onTap: () => app.openSplit(b),
                                                  child: Padding(
                                                      padding: const EdgeInsets.symmetric(vertical: 2),
                                                      child: app.isTagSettled(b)
                                                          ? Text('Settled ✓', style: ts(11, w: w7, c: kGreen))
                                                          : app.tagReceivedRaw(b) > 0
                                                              ? Text('Received ${fmtMask(app.tagReceivedRaw(b))}', style: ts(11, w: w6, c: kPrText))
                                                              : Text('Unpaid ›', style: ts(10, w: w6, c: kMut)))),
                                            ],
                                          ])));
                                    })),
                                ]),
                        ])),
                    if (due.isNotEmpty) ...[
                      gap(18),
                      _fly(
                          0.68,
                          0.90,
                          64,
                          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Text('Bills due', style: ts(16, w: w6)),
                              TextButton(onPressed: () => showSheet(c, const BillsSheet()), child: Text('Manage', style: ts(12, w: w6, c: kPrText))),
                            ]),
                            gap(4),
                            cardBox(
                                Column(children: [
                                  for (final b in due.take(3))
                                    Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 6),
                                        child: Row(children: [
                                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                            Text(b.name, style: ts(14, w: w6)),
                                            Text('Day ${b.dayOfMonth} · #${b.bucket}', style: ts(11, c: b.dayOfMonth <= now.day ? kWr : kMut)),
                                          ])),
                                          Text(fmt(b.amt), style: ts(14, w: w7)),
                                          const SizedBox(width: 8),
                                          OutlinedButton(
                                              onPressed: () {
                                                HapticFeedback.mediumImpact();
                                                app.logBillForCurrentMonth(b);
                                                celebrate();
                                                toast('Logged "${b.name}"');
                                              },
                                              style: OutlinedButton.styleFrom(
                                                  visualDensity: VisualDensity.compact,
                                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                                  side: BorderSide(color: kPr),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                              child: Text('Log', style: ts(11, w: w6, c: kPrText))),
                                        ])),
                                ]),
                                p: const EdgeInsets.symmetric(horizontal: 14, vertical: 6)),
                          ])),
                    ],
                    gap(18),
                    _fly(
                        0.74,
                        0.98,
                        68,
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Latest items', style: ts(16, w: w6)),
                          gap(8),
                          cardBox(
                              latest.isEmpty
                                  ? Text('No items yet', style: ts(11, c: kMut))
                                  : Column(children: [
                                for (final i in latest)
                                  Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
                                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(i.name, style: ts(15, w: w7)), Text('${i.bucket}${i.wallet != 'Cash' ? ' · ${i.wallet}' : ''}', style: ts(11, c: kMut))])),
                                    Text(fmtMask(app.myAmt(i)), style: ts(14, w: w7)),
                                  ])),
                              ]),
                              p: const EdgeInsets.symmetric(horizontal: 14, vertical: 6)),
                        ])),
                  ])),
                  solidSlide: true),
            ])))));
      });
}

void budgetAlert() {
  final l = app.left;
  final ctx = shellCtx ?? navKey.currentContext;
  if (app.cash <= 0) {
    showTopBanner(
      title: 'No budget cap set',
      subtitle: 'Tap to set your cash & wallet balances',
      accent: const Color(0xFFB794FF),
      icon: Icons.account_balance_wallet_outlined,
      onTap: ctx == null ? null : () => showSheet(ctx, const CashSheet()),
    );
    return;
  }
  final over = l < 0;
  final low = !over && l <= app.cash * 0.3;
  final ratio = (app.total / app.cash).clamp(0.0, 1.0);
  final dueN = app.dueBills.length;
  final extra = dueN > 0 ? ' · $dueN bill${dueN == 1 ? '' : 's'} due' : '';
  showTopBanner(
    title: over ? 'Over budget by ${fmtMask(-l)}' : '${fmtMask(l)} left',
    subtitle: '${app.pct}% of ${fmtMask(app.cash)} cap$extra',
    accent: over ? const Color(0xFFFF6B57) : (low ? const Color(0xFFFFC20E) : const Color(0xFF4ADE80)),
    icon: over ? Icons.warning_amber_rounded : (low ? Icons.trending_down_rounded : Icons.check_circle_outline_rounded),
    progressRatio: ratio,
    onTap: ctx == null ? null : () => showSheet(ctx, const CashSheet()),
  );
}

/// Interactive horizontal date carousel spanning past & future days (-15 to +25 days).
/// Cards smoothly scale, lift, and highlight as you swipe left/right across dates.
class _DateCarousel extends StatefulWidget {
  final DateTime now;
  final ValueChanged<DateTime> onSelectDay;
  final VoidCallback onSeeAll;
  const _DateCarousel({required this.now, required this.onSelectDay, required this.onSeeAll});
  @override
  State<_DateCarousel> createState() => _DateCarouselState();
}

class _DateCarouselState extends State<_DateCarousel> {
  static const int _pastDays = 15;
  static const int _futureDays = 25;
  static const int _totalDays = _pastDays + _futureDays + 1;
  late final PageController _pc = PageController(initialPage: _pastDays, viewportFraction: 0.205);
  int _activeIdx = _pastDays;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _jumpToday() {
    HapticFeedback.lightImpact();
    _pc.animateToPage(_pastDays, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final focusedDate = addDays(widget.now, _activeIdx - _pastDays);
    final awayFromToday = _activeIdx != _pastDays;
    return Column(children: [
      SizedBox(
          height: 76,
          child: PageView.builder(
              controller: _pc,
              itemCount: _totalDays,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (i) {
                HapticFeedback.selectionClick();
                setState(() => _activeIdx = i);
              },
              itemBuilder: (_, idx) {
                final d = addDays(widget.now, idx - _pastDays);
                final k = dkey(d);
                final isToday = k == app.today;
                final hasHist = app.hist.containsKey(k);
                return AnimatedBuilder(
                    animation: _pc,
                    builder: (_, _) {
                      final page = _pc.hasClients && _pc.position.haveDimensions ? (_pc.page ?? _activeIdx.toDouble()) : _activeIdx.toDouble();
                      final dist = (page - idx).abs();
                      final focus = (1.0 - (dist / 2.2)).clamp(0.0, 1.0);
                      final sc = 0.86 + 0.18 * Curves.easeOutCubic.transform(focus);
                      final dy = (1.0 - focus) * 5.0;
                      final isCenter = dist < 0.45;
                      return Transform.translate(
                          offset: Offset(0, dy),
                          child: Transform.scale(
                              scale: sc,
                              child: Opacity(
                                  opacity: 0.62 + 0.38 * focus,
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                                      child: ScaleTap(
                                          scale: 0.92,
                                          onTap: () {
                                            if (_activeIdx != idx) {
                                              _pc.animateToPage(idx, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
                                            }
                                            widget.onSelectDay(d);
                                          },
                                          child: AnimatedContainer(
                                              duration: const Duration(milliseconds: 200),
                                              curve: Curves.easeOutCubic,
                                              decoration: BoxDecoration(
                                                color: isToday ? Colors.white : (isCenter ? Colors.white.withValues(alpha: 0.28) : kW18),
                                                borderRadius: BorderRadius.circular(15),
                                                border: Border.all(
                                                  color: isToday
                                                      ? Colors.white
                                                      : (isCenter ? Colors.white.withValues(alpha: 0.72) : Colors.white.withValues(alpha: 0.12)),
                                                  width: isCenter ? 1.4 : 1.0,
                                                ),
                                              ),
                                              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                                Text(kWd[d.weekday % 7], style: ts(10, w: isCenter ? w6 : FontWeight.w400, c: isToday ? const Color(0xFF5B2FD0) : Colors.white)),
                                                Text(two(d.day), style: ts(16, w: w7, c: isToday ? const Color(0xFF5B2FD0) : Colors.white, tabular: true)),
                                                Icon(Icons.circle, size: 5, color: hasHist ? (isToday ? const Color(0xFF5B2FD0) : Colors.white) : Colors.transparent),
                                              ])))))));
                    });
              })),
      gap(4),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Row(children: [
          const Icon(Icons.circle, size: 5, color: Colors.white),
          const SizedBox(width: 4),
          Text(awayFromToday ? '${m3(focusedDate)} ${focusedDate.day}, ${focusedDate.year}' : 'Has a saved list', style: ts(10, w: awayFromToday ? w6 : FontWeight.w400, c: Colors.white)),
        ]),
        Row(mainAxisSize: MainAxisSize.min, children: [
          AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: awayFromToday
                  ? TextButton(
                      key: const ValueKey('today-btn'),
                      onPressed: _jumpToday,
                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8)),
                      child: Text('Today ↺', style: ts(10, w: w7, c: const Color(0xFFFFD54F))))
                  : const SizedBox.shrink(key: ValueKey('today-empty'))),
          TextButton(
              onPressed: widget.onSeeAll,
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 6)),
              child: Text('See all ›', style: ts(10, c: Colors.white))),
        ]),
      ]),
    ]);
  }
}

class CashSheet extends StatefulWidget {
  final String? tag;
  final String wallet;
  const CashSheet({super.key, this.tag, this.wallet = 'Cash'});
  @override
  State<CashSheet> createState() => _CashState();
}
class _CashState extends State<CashSheet> {
  late String _wallet = widget.wallet;
  double get cur => widget.tag == null ? (app.wallets[_wallet] ?? 0) : (app.bcash[widget.tag] ?? 0);
  late String raw = cur > 0 ? numStr(cur) : '';

  void _switchWallet(String w) {
    setState(() {
      _wallet = w;
      final c = app.wallets[w] ?? 0;
      raw = c > 0 ? numStr(c) : '';
    });
  }

  void key(String k) {
    HapticFeedback.lightImpact();
    setState(() {
      if (k == '⌫') { if (raw.isNotEmpty) raw = raw.substring(0, raw.length - 1); }
      else if (k == '.') { if (!raw.contains('.')) raw += raw.isEmpty ? '0.' : '.'; }
      else {
        if (raw.contains('.') && raw.split('.')[1].length >= 2) return;
        if (raw.length < 9) raw += k;
      }
    });
  }
  @override
  Widget build(BuildContext context) {
    final tg = widget.tag;
    final v = double.tryParse(raw) ?? 0.0;
    final spent = tg == null ? app.walletSpent(_wallet) : app.bt(tg);
    final left = v - spent, p = v > 0 ? math.min(100, (spent / v * 100).round()) : 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Expanded(child: Text(tg == null ? '$_wallet balance' : 'Budget · $tg', style: ts(20, w: w7))),
        closeBtn(context),
      ]),
      if (tg == null) ...[
        gap(12),
        walletPicker(_wallet, _switchWallet),
      ],
      gap(14),
      Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(border: Border.all(color: kPr, width: 2), borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Was ${fmt(cur)}', style: ts(11, c: kMut, tabular: true)),
            AnimatedSwitcher(
                duration: const Duration(milliseconds: 120),
                transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(anim), alignment: Alignment.centerLeft, child: child)),
                child: Align(
                    key: ValueKey(raw),
                    alignment: Alignment.centerLeft,
                    child: Text('₱${raw.isEmpty ? '0' : raw}', style: ts(34, w: w7, ls: -0.8, tabular: true)))),
          ])),
      gap(12),
      Row(children: [
        for (final n in [100, 500, 1000])
          Padding(padding: const EdgeInsets.only(right: 8), child: ScaleTap(
              scale: 0.92,
              onTap: () { HapticFeedback.lightImpact(); setState(() => raw = numStr((double.tryParse(raw) ?? 0.0) + n)); },
              child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: kSel, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLn)),
                  child: Text('+₱$n', style: ts(12, w: w6, c: kPrText, tabular: true))))),
      ]),
      gap(8),
      cardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('After saving', style: ts(11, c: kMut)), Text('${fmt(left)} left', style: ts(11, w: w7, c: left >= 0 ? kGreen : kWr, tabular: true))]),
        gap(6), progress(p, track: kLn, fill: left < 0 ? kWr : kPr), gap(6),
        Text('${fmt(spent)} spent · $p% used', style: ts(11, c: kMut, tabular: true)),
      ]), color: kBg, r: 14, p: const EdgeInsets.all(12)),
      gap(8),
      GridView.count(crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 2.4, children: [
        for (final k in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', '⌫'])
          ScaleTap(
              scale: 0.86,
              onTap: () => key(k),
              child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: kLn)),
                  child: Text(k, style: ts(20, w: w6)))),
      ]),
      gap(14),
      bigBtn(tg == null ? 'Save $_wallet balance' : 'Save budget', () {
        final x = raw.isEmpty ? 0.0 : double.tryParse(raw);
        if (x == null || x < 0) { toast('Enter an amount'); return; }
        if (tg == null) { app.saveWallet(_wallet, x); } else { app.saveBucketCash(tg, x); }
        Navigator.pop(context); toast(tg == null ? '$_wallet balance saved' : 'Budget saved for $tg');
      }),
    ]);
  }
}

class CalendarSheet extends StatefulWidget {
  final String initial;
  const CalendarSheet({super.key, required this.initial});
  @override
  State<CalendarSheet> createState() => _CalState();
}
class _CalState extends State<CalendarSheet> {
  late String cd = widget.initial;
  late DateTime cm = DateTime(toD(widget.initial).year, toD(widget.initial).month, 1);
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: app,
      builder: (c, _) {
        final y = cm.year, mo = cm.month, first = DateTime(y, mo, 1).weekday % 7, n = DateTime(y, mo + 1, 0).day, mk = '$y-${two(mo)}';
        final count = app.hist.entries.where((e) => e.key.startsWith(mk)).fold(0, (a, e) => a + e.value.lists.length);
        final H = app.hist[cd];
        final parts = H == null
            ? <MapEntry<Color, double>>[]
            : H.rows.map((r) => r.bucket).toSet().map((b) => MapEntry(app.col(b)[1], H.rows.where((r) => r.bucket == b).fold(0.0, (a, r) => a + r.own))).where((e) => e.value > 0).toList();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Spending history', style: ts(20, w: w7)),
            TextButton(onPressed: () => setState(() { cd = app.today; cm = DateTime(app.now.year, app.now.month, 1); }), child: Text('Today', style: ts(13, w: w6, c: kPr))),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(children: [
              IconButton(onPressed: () => setState(() => cm = DateTime(y, mo - 1, 1)), icon: Icon(Icons.chevron_left, color: kPr)),
              Text('${kMonths[mo - 1]} $y', style: ts(14, w: w7)),
              IconButton(onPressed: () => setState(() => cm = DateTime(y, mo + 1, 1)), icon: Icon(Icons.chevron_right, color: kPr)),
            ]),
            Text('$count saved lists', style: ts(11, c: kMut)),
          ]),
          Row(children: [for (final d in ['S', 'M', 'T', 'W', 'T', 'F', 'S']) Expanded(child: Center(child: Text(d, style: ts(11, c: kMut))))]),
          GridView.count(crossAxisCount: 7, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), childAspectRatio: 1.1, children: [
            for (var k = 0; k < first; k++) const SizedBox(),
            for (var d = 1; d <= n; d++)
              Builder(builder: (_) {
                final k = '$mk-${two(d)}', sel = k == cd, saved = app.hist.containsKey(k);
                return ScaleTap(
                    scale: 0.88,
                    haptic: true,
                    onTap: () => setState(() => cd = k),
                    child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.all(2),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: sel ? kPr : Colors.transparent, borderRadius: BorderRadius.circular(12), border: (k == app.today && !sel) ? Border.all(color: kPr, width: 2) : null),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text('$d', style: ts(13, w: saved ? w7 : FontWeight.w500, c: sel ? Colors.white : kInk)),
                          if (saved) Icon(Icons.circle, size: 4, color: sel ? Colors.white : kPr),
                        ])));
              }),
          ]),
          gap(6),
          Row(children: [Icon(Icons.circle, size: 5, color: kPr), const SizedBox(width: 4), Text('Saved day', style: ts(11, c: kMut))]),
          gap(10),
          cardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (H != null) ...[
              Row(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(dayLabel(cd), style: ts(15, w: w7)), Text('${H.rows.length} items · ${H.lists.length} list${H.lists.length > 1 ? 's' : ''}', style: ts(11, c: kMut))]),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(fmt(H.sum), style: ts(20, w: w7)), Text('of ${fmt(H.cap)}', style: ts(11, c: kMut))]),
              ]),
              gap(8), segBar(parts), gap(8),
              bigBtn('View this list', () {
                final nav = Navigator.of(context);
                nav.pop();
                nav.push(fadeSlideRoute(DayPage(cd)));
              }),
            ] else ...[
              Text('No saved list on ${dayLabel(cd)}.', style: ts(11, c: kMut)),
              gap(10),
              bigBtn('+ Log expense for this day', () => historyItemDialog(context, cd), white: true),
            ],
          ]), color: kBg, r: 18),
        ]);
      });
}

class DayPage extends StatelessWidget {
  final String k;
  const DayPage(this.k, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: app,
      builder: (c, _) {
        final H = app.hist[k];
        if (H == null) {
          return Scaffold(
              backgroundColor: kBg,
              body: SafeArea(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                titleRow(dayLabel(k), () => Navigator.pop(c)),
                Padding(
                    padding: const EdgeInsets.all(18),
                    child: cardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('No saved items for this day.', style: ts(13, c: kMut)),
                      gap(12),
                      bigBtn('+ Add expense', () => historyItemDialog(c, k)),
                    ]))),
              ])));
        }
        final rows = H.rows, sp = H.sum;
        final parts = rows.map((r) => r.bucket).toSet().map((b) => MapEntry(b, rows.where((r) => r.bucket == b).fold(0.0, (a, r) => a + r.own))).where((e) => e.value > 0).toList();
        return Scaffold(
            backgroundColor: kBg,
            body: SafeArea(child: ListView(padding: const EdgeInsets.only(bottom: 30), children: [
              titleRow(
                dayLabel(k),
                () => Navigator.pop(c),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  softBtn('+ Add', () => historyItemDialog(c, k)),
                  const SizedBox(width: 6),
                  IconButton(
                      tooltip: 'Delete saved day',
                      onPressed: () async {
                        final ok = await showAnimDialog<bool>(
                            context: c,
                            builder: (d) => AlertDialog(
                                backgroundColor: kCard,
                                title: const Text('Delete saved day?'),
                                content: Text('Remove all saved items from ${dayLabel(k)}?'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                                  TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete', style: TextStyle(color: kWr))),
                                ]));
                        if (ok == true) {
                          app.deleteHistoryDay(k);
                          if (c.mounted) Navigator.pop(c);
                          toast('Saved day deleted');
                        }
                      },
                      icon: const Icon(Icons.delete_outline_rounded, color: kWr, size: 22)),
                ]),
              ),
              FadeSlideIn(
                  delayMs: 80,
                  durationMs: 540,
                  offsetY: 28,
                  child: cardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('You spent', style: ts(11, c: kMut)),
                    Text.rich(TextSpan(children: [TextSpan(text: fmt(sp), style: ts(30, w: w7)), TextSpan(text: ' / ${fmt(H.cap)}', style: ts(11, c: kMut))])),
                    gap(8), segBar([for (final p in parts) MapEntry(app.col(p.key)[1], p.value)]), gap(8),
                    Wrap(spacing: 12, runSpacing: 4, children: [for (final p in parts) Text('● ${p.key} ${fmt(p.value)}', style: ts(11, c: app.col(p.key)[1]))]),
                    gap(8),
                    Text(H.cap >= sp ? '${fmt(H.cap - sp)} under budget' : '${fmt(sp - H.cap)} over budget', style: ts(11, w: w6, c: H.cap >= sp ? const Color(0xFF14683A) : kWr)),
                  ]), m: const EdgeInsets.symmetric(horizontal: 18), r: 18, p: const EdgeInsets.all(16))),
              gap(12),
              for (var li = 0; li < H.lists.length; li++) ...[
                if (li > 0) gap(10),
                FadeSlideIn(
                    delayMs: math.min(180 + li * 100, 560),
                    durationMs: 540,
                    offsetY: 30,
                    child: cardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (H.lists.length > 1)
                    Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 4),
                        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text('List ${li + 1}', style: ts(12, w: w7, c: kMut)),
                          Text(fmt(H.lists[li].fold(0.0, (a, x) => a + x.own)), style: ts(12, w: w7, c: kPrText)),
                        ])),
                  for (var ri = 0; ri < H.lists[li].length; ri++)
                    Builder(builder: (_) {
                      final r = H.lists[li][ri];
                      final listIdx = li, rowIdx = ri, dayCap = H.cap;
                      void deleteRow() {
                        app.deleteHistoryItem(k, listIdx, rowIdx);
                        toast('Deleted "${r.name}"', actionLabel: 'Undo', onAction: () => app.restoreHistoryItem(k, listIdx, rowIdx, r, cap: dayCap));
                      }
                      return Dismissible(
                          key: ValueKey('hist-$k-$li-$ri-${r.name}-${r.own}'),
                          direction: DismissDirection.endToStart,
                          background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 16),
                              margin: const EdgeInsets.symmetric(vertical: 2),
                              decoration: BoxDecoration(color: kWr, borderRadius: BorderRadius.circular(12)),
                              child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 22)),
                          onDismissed: (_) {
                            HapticFeedback.mediumImpact();
                            deleteRow();
                          },
                          child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
                            Icon(Icons.check_box, color: kPr.withValues(alpha: .6), size: 22), const SizedBox(width: 10),
                            Expanded(child: Text(r.name, style: ts(14, w: FontWeight.w500))), const SizedBox(width: 6), ConstrainedBox(constraints: const BoxConstraints(maxWidth: 110), child: TagChip(r.bucket)), const SizedBox(width: 6),
                            Text(fmt(r.own), textAlign: TextAlign.right, style: ts(13, w: w7)),
                            PopupMenuButton<String>(
                                icon: Icon(Icons.more_vert, size: 18, color: kMut),
                                onSelected: (v) {
                                  if (v == 'edit') {
                                    historyItemDialog(c, k, listIndex: listIdx, rowIndex: rowIdx, existing: r);
                                  } else if (v == 'del') {
                                    deleteRow();
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'edit', child: Text('✎  Edit')),
                                  PopupMenuItem(value: 'del', child: Text('🗑  Delete', style: TextStyle(color: kWr))),
                                ]),
                          ])));
                    }),
                ]), m: const EdgeInsets.symmetric(horizontal: 18), r: 18, p: const EdgeInsets.symmetric(horizontal: 14, vertical: 4))),
              ],
              FadeSlideIn(
                  delayMs: 280,
                  durationMs: 540,
                  offsetY: 28,
                  child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [
                    bigBtn('Reuse for today', () { app.reuse(k); Navigator.popUntil(c, (r) => r.isFirst); toast('Items copied to today’s list'); }),
                    gap(8),
                    bigBtn('Back to calendar', () {
                      Navigator.pop(c);
                      final sc = shellCtx;
                      if (sc != null && sc.mounted) showSheet(sc, CalendarSheet(initial: k));
                    }, white: true),
                  ]))),
            ])));
      });
}

void historyItemDialog(BuildContext c, String dayKey, {int listIndex = 0, int? rowIndex, HRow? existing}) {
  final nameC = TextEditingController(text: existing?.name ?? '');
  final amtC = TextEditingController(text: existing != null ? numStr(existing.own) : '');
  final tagChoices = <String>{...app.buckets, ...app.tagTemplates}.toList();
  String tag = existing?.bucket ?? (tagChoices.isNotEmpty ? tagChoices.first : 'General');
  final customTagC = TextEditingController();
  showAnimDialog(
      context: c,
      builder: (ctx) => StatefulBuilder(
          builder: (ctx, setD) => AlertDialog(
              backgroundColor: kCard,
              title: Text(existing == null ? 'Log expense · ${dayLabel(dayKey)}' : 'Edit history item'),
              content: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                TextField(controller: nameC, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Item name')),
                TextField(controller: amtC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount (₱)')),
                gap(12),
                Text('Tag', style: ts(11, w: w6, c: kMut)),
                gap(6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final b in tagChoices)
                    ChoiceChip(
                        label: Text(b, style: ts(11, w: w6, c: tag == b ? Colors.white : kInk)),
                        selected: tag == b,
                        selectedColor: kPr,
                        backgroundColor: kBg,
                        onSelected: (_) => setD(() { tag = b; customTagC.clear(); })),
                ]),
                gap(8),
                TextField(
                    controller: customTagC,
                    decoration: const InputDecoration(labelText: 'Or type a new tag', isDense: true),
                    onChanged: (v) { if (v.trim().isNotEmpty) setD(() => tag = v.trim()); }),
              ])),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: kPr),
                    onPressed: () {
                      final n = nameC.text.trim();
                      final a = double.tryParse(amtC.text);
                      final finalTag = customTagC.text.trim().isNotEmpty ? customTagC.text.trim() : tag;
                      if (n.isEmpty || a == null || a <= 0 || finalTag.isEmpty) {
                        toast('Enter a valid name, amount, and tag');
                        return;
                      }
                      if (existing != null && rowIndex != null) {
                        app.editHistoryItem(dayKey, listIndex, rowIndex, n, a, finalTag);
                        toast('History item updated');
                      } else {
                        app.addHistoryItem(dayKey, n, a, finalTag, listIndex: listIndex);
                        toast('Expense logged to ${dayLabel(dayKey)}');
                      }
                      Navigator.pop(ctx);
                    },
                    child: const Text('Save')),
              ])));
}
