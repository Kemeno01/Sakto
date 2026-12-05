part of 'main.dart';

class SplitPage extends StatelessWidget {
  const SplitPage({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: app,
      builder: (c, _) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                  position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(anim),
                  child: child)),
          child: (app.splitTag != null && app.buckets.contains(app.splitTag))
              ? TripSplitter(key: ValueKey('trip-${app.splitTag}'), tag: app.splitTag!)
              : const SplitHome(key: ValueKey('split-home'))));
}

class SplitHome extends StatelessWidget {
  const SplitHome({super.key});
  @override
  Widget build(BuildContext context) => SafeArea(bottom: false, child: ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 114), children: [
    FadeSlideIn(delayMs: 40, durationMs: 480, offsetY: 20, child: Padding(padding: const EdgeInsets.only(top: 16, bottom: 8), child: Text('Split', style: ts(22, w: w7, ls: -0.4)))),
    if (app.buckets.isEmpty) FadeSlideIn(delayMs: 120, child: cardBox(Text('No tags created.', style: ts(11, c: kMut)))),
    for (var idx = 0; idx < app.buckets.length; idx++)
      Padding(padding: const EdgeInsets.only(bottom: 12), child: FadeSlideIn(
          delayMs: math.min(100 + idx * 85, 520),
          durationMs: 540,
          offsetY: 30,
          child: Builder(builder: (_) {
        final b = app.buckets[idx];
        final s = app.spOf(b), r = app.calcSplit(b), per = r.per, base = r.base;
        final grand = math.max(0.0, base + app.effFee(s, base) - app.effDisc(s, base));
        final coll = per.entries.fold(0.0, (a, e) => a + (e.value.total - app.recvOf(b, e.key, e.value.total)));
        return ScaleTap(
            scale: 0.975,
            haptic: true,
            onTap: () => s.mode == null ? showSheet(context, SplitModeSheet(b)) : app.openSplit(b),
            child: cardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Flexible(child: TagChip(b)),
                const SizedBox(width: 8),
                Text(
                    '${s.mode == 'item' ? 'Itemized' : s.mode == 'equal' ? 'Equal split' : 'Not set yet'}${s.mode != null && s.paidBy != 'Me' ? ' · Paid by ${s.paidBy}' : ''}',
                    style: ts(11, c: kMut)),
              ]),
              gap(10),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  MoneyText(grand, style: ts(20, w: w7, ls: -0.4)),
                  Text('Your Total ${fmt(app.bt(b))}', style: ts(11, w: w6, c: kPrText, tabular: true)),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  avStack(s.people, 26), gap(4),
                  Text(
                      '${s.people.length} ${s.people.length == 1 ? 'person' : 'people'}${coll > 0.005 ? ' · ${s.paidBy == 'Me' ? 'to collect' : 'unpaid'} ${fmt(coll)}' : (app.isTagSettled(b) ? ' · Settled ✓' : '')}',
                      style: ts(11, c: app.isTagSettled(b) ? kGreen : kMut, tabular: true)),
                ]),
              ]),
            ])));
      }))),
  ]));
}

class SplitModeSheet extends StatelessWidget {
  final String tag;
  const SplitModeSheet(this.tag, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = app.spOf(tag);
    Widget opt(String m, String t) => Padding(padding: const EdgeInsets.only(top: 10), child: InkWell(
        onTap: () { app.startSplit(tag, m); Navigator.pop(context); }, borderRadius: BorderRadius.circular(14),
        child: Container(width: double.infinity, padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: s.mode == m ? kSel : kCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: s.mode == m ? kPr : kLn, width: s.mode == m ? 2 : 1)),
            child: Text(t, style: ts(15, w: w7)))));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Splitting Option', style: ts(20, w: w7)), const SizedBox(height: 2),
          Text('$tag · ${fmt(app.checked.where((i) => i.bucket == tag).fold(0.0, (a, i) => a + i.amt))}', style: ts(13, c: kMut)),
        ])),
        closeBtn(context),
      ]),
      opt('equal', 'Split equally'),
      opt('item', 'Itemized split'),
    ]);
  }
}

class TripSplitter extends StatefulWidget {
  final String tag;
  const TripSplitter({super.key, required this.tag});
  @override
  State<TripSplitter> createState() => _TripState();
}
class _TripState extends State<TripSplitter> {
  final open = <String>{};
  @override
  Widget build(BuildContext context) {
    final t = widget.tag, s = app.spOf(t), r = app.calcSplit(t), per = r.per, base = r.base, eq = s.mode == 'equal';
    final items = app.checked.where((i) => i.bucket == t).toList();
    final dAmt = app.effDisc(s, base), fAmt = app.effFee(s, base), grand = math.max(0.0, base + fAmt - dAmt);
    final payers = per.keys;
    final collect = payers.fold(0.0, (a, p) => a + (per[p]!.total - app.recvOf(t, p, per[p]!.total)));
    final received = payers.fold(0.0, (a, p) => a + app.recvOf(t, p, per[p]!.total));
    final toReturn = payers.fold(0.0, (a, p) {
      final g = s.given[p] ?? 0, tot = per[p]!.total;
      return a + (((s.paid[p] ?? 0) == 1 && g > tot + 0.005 && s.changed[p] != true) ? g - tot : 0.0);
    });
    final myShare = per['Me']?.total ?? 0.0;
    final iOweFriend = s.paidBy != 'Me' && myShare > 0.005 && app.recvOf(t, 'Me', myShare) < myShare - 0.005;
    Widget unitToggle(bool isPct, ValueChanged<bool> onSet) => Row(mainAxisSize: MainAxisSize.min, children: [
      for (final opt in [(false, '₱'), (true, '%')])
        ScaleTap(
            scale: 0.90,
            haptic: true,
            onTap: () => onSet(opt.$1),
            child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                margin: const EdgeInsets.only(left: 4),
                decoration: BoxDecoration(color: isPct == opt.$1 ? kPr : kLn, borderRadius: BorderRadius.circular(6)),
                child: Text(opt.$2, style: ts(11, w: w7, c: isPct == opt.$1 ? Colors.white : kMut)))),
    ]);
    Widget presetChip(String label, bool active, VoidCallback onTap) => ScaleTap(
        scale: 0.94,
        haptic: true,
        onTap: onTap,
        child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
                color: active ? kPr : kSel,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: active ? kPr : kLn)),
            child: Text(label, style: ts(11, w: w6, c: active ? Colors.white : kPrText))));
    return SafeArea(bottom: false, child: ListView(padding: const EdgeInsets.only(bottom: 114), children: [
      FadeSlideIn(delayMs: 40, durationMs: 480, offsetY: 18, child: titleRow('Trip Splitter', app.backToTags, trailing: softBtn('${eq ? 'Equal' : 'Itemized'} ▾', () => showSheet(context, SplitModeSheet(t))))),
      FadeSlideIn(
          delayMs: 110,
          durationMs: 540,
          offsetY: 28,
          child: cardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Whole bill', style: ts(11, c: kMut)), const SizedBox(width: 8), Flexible(child: TagChip(t))]),
            MoneyText(grand, style: ts(32, w: w7, ls: -1.0)),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Your Total: ${fmt(app.bt(t))}', style: ts(12, w: w6, c: kPrText, tabular: true)),
              if (base != grand) Text('Subtotal ${fmt(base)}', style: ts(11, c: kMut, tabular: true)),
            ]),
          ]), m: const EdgeInsets.fromLTRB(18, 0, 18, 12), r: 18, p: const EdgeInsets.all(16))),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FadeSlideIn(
            delayMs: 190,
            durationMs: 540,
            offsetY: 28,
            child: cardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('People in $t', style: ts(15, w: w6)), gap(10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final p in s.people)
              Container(
                  padding: EdgeInsets.fromLTRB(4, 4, p == 'Me' ? 12 : 4, 4),
                  decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(20), border: Border.all(color: kLn)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    dotAv(p, 24, border: false),
                    const SizedBox(width: 7),
                    Text(p, style: ts(12, w: w6, c: kInk)),
                    if (p != 'Me') InkWell(onTap: () => app.rmPerson(t, p), child: Padding(padding: const EdgeInsets.all(4), child: Icon(Icons.close_rounded, size: 14, color: kMut))),
                  ])),
            InkWell(onTap: () => showSheet(context, PersonSheet(t)), borderRadius: BorderRadius.circular(20),
                child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(20), border: Border.all(color: kLn)),
                    child: Text('+ Add', style: ts(12, w: w6, c: kInk)))),
          ]),
          if (s.people.length > 1) ...[
            gap(12),
            Text('Paid by', style: ts(11, w: w6, c: kMut)),
            gap(6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final p in s.people)
                InkWell(
                    onTap: () => app.setPaidBy(t, p),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                            color: s.paidBy == p ? kPr : kBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: s.paidBy == p ? kPr : kLn)),
                        child: Text(p, style: ts(11, w: w6, c: s.paidBy == p ? Colors.white : kInk)))),
            ]),
          ],
        ]))),
        gap(12),
        FadeSlideIn(
            delayMs: 260,
            durationMs: 540,
            offsetY: 28,
            child: cardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Orders', style: ts(15, w: w6)), gap(4),
              if (items.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text('No checked items.', style: ts(11, c: kMut))),
              for (final i in items) orderRow(context, i),
            ]))),
        gap(12),
        FadeSlideIn(
            delayMs: 330,
            durationMs: 540,
            offsetY: 28,
            child: cardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Fees & discounts', style: ts(15, w: w6)), gap(10),
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Discount', style: ts(11, c: kMut)),
                unitToggle(s.discPct, (pct) => app.setDiscPct(t, pct)),
              ]),
              gap(4),
              NumField(key: ValueKey('$t-d-${s.discPct}-${s.scVatExempt}'), value: s.disc, onChanged: (v) => app.setDisc(t, v)),
            ])),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Tax / service', style: ts(11, c: kMut)),
                unitToggle(s.feePct, (pct) => app.setFeePct(t, pct)),
              ]),
              gap(4),
              NumField(key: ValueKey('$t-f-${s.feePct}-${s.fee == 10 || s.fee == 5}'), value: s.fee, onChanged: (v) => app.setFee(t, v)),
            ])),
          ]),
          gap(10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            presetChip('20% SC/PWD (VAT-ex)', s.scVatExempt, () => app.setScVatExempt(t, !s.scVatExempt)),
            presetChip('+10% Service', s.feePct && (s.fee - 10).abs() < 0.01, () {
              if (s.feePct && (s.fee - 10).abs() < 0.01) { app.setFee(t, 0); } else { app.setFeePct(t, true); app.setFee(t, 10); }
            }),
            presetChip('+5% Service', s.feePct && (s.fee - 5).abs() < 0.01, () {
              if (s.feePct && (s.fee - 5).abs() < 0.01) { app.setFee(t, 0); } else { app.setFeePct(t, true); app.setFee(t, 5); }
            }),
          ]),
          if (dAmt > 0.005 || fAmt > 0.005) ...[
            gap(8),
            Text(
                'Applied: ${[if (dAmt > 0.005) '−${fmt(dAmt)} disc', if (fAmt > 0.005) '+${fmt(fAmt)} fee'].join(' · ')}',
                style: ts(11, w: w6, c: kPrText)),
          ],
        ]))),
        gap(12),
        FadeSlideIn(
            delayMs: 400,
            durationMs: 560,
            offsetY: 30,
            child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: kDeep, borderRadius: BorderRadius.circular(18)),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.paidBy == 'Me' ? 'Still to collect' : 'Still owed to ${s.paidBy}', style: ts(12, c: Colors.white70)),
                  MoneyText(collect, style: ts(19, w: w7, c: Colors.white, ls: -0.4)),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(s.paidBy == 'Me' ? 'Received' : 'Paid to ${s.paidBy}', style: ts(12, c: Colors.white70)),
                  MoneyText(received, style: ts(19, w: w7, c: const Color(0xFF9CF0BC), ls: -0.4)),
                ]),
              ]),
              if (iOweFriend) Padding(padding: const EdgeInsets.only(top: 10), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Your share to pay ${s.paidBy}', style: ts(12, c: Colors.white)),
                Text(fmt(myShare - app.recvOf(t, 'Me', myShare)), style: ts(14, w: w7, c: const Color(0xFFFFD27A))),
              ])),
              if (toReturn > 0) Padding(padding: const EdgeInsets.only(top: 10), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Change to give back', style: ts(12, c: Colors.white)), Text(fmt(toReturn), style: ts(14, w: w7, c: const Color(0xFFFFD27A))),
              ])),
              if (per.isNotEmpty) ...[
                gap(12),
                SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: OutlinedButton.icon(
                        onPressed: () => showSheet(context, SplitSummarySheet(t)),
                        icon: const Icon(Icons.share_rounded, size: 16, color: Colors.white),
                        label: Text('Copy / Share Split Summary', style: ts(12, w: w6, c: Colors.white)),
                        style: OutlinedButton.styleFrom(
                            backgroundColor: kW18,
                            side: const BorderSide(color: Colors.white38),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
              ],
            ]))),
        gap(14), FadeSlideIn(delayMs: 450, child: Text('Who pays what', style: ts(15, w: w6))), gap(8),
        if (per.isEmpty) cardBox(Text('No checked items', style: ts(11, c: kMut))),
        for (var pi = 0; pi < per.length; pi++)
          FadeSlideIn(delayMs: math.min(480 + pi * 80, 780), durationMs: 520, offsetY: 28, child: personCard(t, s, per.keys.elementAt(pi), per.values.elementAt(pi), base)),
      ])),
    ]));
  }

  Widget orderRow(BuildContext context, Item i) {
    final s = app.spOf(i.bucket), P = app.owners(i), each = '${fmt(i.amt / P.length)} each';
    String lab; Color col, bar;
    if (P.length == 1) { lab = 'Only ${P[0]} · not split'; col = kInk; bar = kPr; }
    else if (P.length == s.people.length) { lab = 'Everyone · $each'; col = kMut; bar = kLn; }
    else { lab = 'Shared by ${P.join(', ')} · $each'; col = kMut; bar = kLn; }
    return InkWell(
        onTap: () {
          if (s.mode == 'equal') { toast('Switch to Itemized to choose who ordered what'); return; }
          showSheet(context, OwnerSheet(i));
        },
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: IntrinsicHeight(child: Row(children: [
          Container(width: 5, decoration: BoxDecoration(color: bar, borderRadius: BorderRadius.circular(3))), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${i.name}${i.qty > 1 ? ' ×${i.qty}' : ''}', style: ts(14, w: w7)), gap(4),
            Row(children: [avStack(P, 24), const SizedBox(width: 10), Expanded(child: Text(lab, style: ts(11, w: w6, c: col)))]),
          ])),
          Text(fmt(i.amt), style: ts(14, w: w7)),
        ]))));
  }

  Widget personCard(String t, SplitCfg s, String p, PerPerson o, double base) {
    final isOpen = open.contains(p), paid = s.paid[p] ?? 0, given = s.given[p] ?? 0, chg = given - o.total;
    final isPayer = p == s.paidBy;
    final dAmt = app.effDisc(s, base), fAmt = app.effFee(s, base);
    void askCash() async {
      final wasSettled = app.isTagSettled(t);
      await showSheet(context, CashGivenSheet(t, p, o.total));
      if (!wasSettled && app.isTagSettled(t)) {
        HapticFeedback.mediumImpact();
        celebrate();
        toast('$t is all settled!');
      }
    }
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: cardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Expanded(child: Row(children: [
          InkWell(
              onTap: () => showSheet(context, FriendProfileSheet(p)),
              customBorder: const CircleBorder(),
              child: dotAv(p, 36)),
          const SizedBox(width: 12),
          Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(child: Text(p, style: ts(15, w: w7), overflow: TextOverflow.ellipsis)),
              if (isPayer && s.people.length > 1) ...[
                const SizedBox(width: 6),
                Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: kSel, borderRadius: BorderRadius.circular(8)),
                    child: Text('Counter', style: ts(10, w: w6, c: kPrText))),
              ],
            ]),
            Text('Subtotal ${fmt(o.sub)}', style: ts(11, c: kMut)),
          ])),
        ])),
        Row(children: [
          Text(fmt(o.total), style: ts(17, w: w7)),
          IconButton(
              tooltip: 'Copy share',
              visualDensity: VisualDensity.compact,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: app.formatSplitSummary(t, includeItems: true, onlyPerson: p)));
                toast('Copied $p’s breakdown');
              },
              icon: Icon(Icons.copy_rounded, size: 16, color: kMut)),
        ]),
      ]),
      InkWell(onTap: () => setState(() { if (isOpen) { open.remove(p); } else { open.add(p); } }), child: Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text(isOpen ? 'Hide items ▲' : 'View items ▼', style: ts(12, w: w6, c: kPr)))),
      slideReveal(isOpen, Column(children: [
        for (final l in o.lines) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Flexible(child: Text(l.name, style: ts(12))), Text(fmt(l.amt), style: ts(12))])),
        const Divider(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Discount share', style: ts(12)), Text(fmt(base > 0 ? -dAmt * o.sub / base : 0), style: ts(12))]),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Fee share', style: ts(12)), Text(fmt(base > 0 ? fAmt * o.sub / base : 0), style: ts(12))]),
        gap(6),
      ])),
      SlidingSegment<int>(
          items: [
            (0, 'Unpaid'),
            (1, 'Cash'),
            (2, isPayer ? 'GCash' : (p == 'Me' ? 'GCash sent' : 'GCash received')),
          ],
          value: paid,
          height: 34,
          radius: 8,
          fontSize: 11,
          thumbColor: (v) => v == 0 ? kWr : kPr,
          activeTextColor: (_) => Colors.white,
          onChanged: (v) {
            if (v == 1) {
              askCash();
            } else {
              final wasSettled = app.isTagSettled(t);
              app.setPaid(t, p, v);
              if (!wasSettled && app.isTagSettled(t)) {
                HapticFeedback.mediumImpact();
                celebrate();
                toast('$t is all settled!');
              }
            }
          }),
      slideReveal(paid == 1 && given > 0, Column(children: [
        gap(8),
        cardBox(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(p == 'Me' ? 'You gave ${fmt(given)}' : '$p gave ${fmt(given)}', style: ts(12, w: w6)),
            InkWell(onTap: askCash, child: Padding(padding: const EdgeInsets.all(4), child: Text('Edit', style: ts(12, w: w6, c: kPrText)))),
          ]),
          gap(4),
          if (chg < -0.005) Text('Short by ${fmt(-chg)}. Still to collect.', style: ts(12, w: w7, c: kWr))
          else if (chg <= 0.005) Text('Exact amount. No change needed.', style: ts(12, c: kMut))
          else ...[
              Text('Change to give back: ${fmt(chg)}', style: ts(15, w: w7)), gap(8),
              SlidingSegment<bool>(
                  items: const [(false, 'Change not given'), (true, 'Change given ✓')],
                  value: s.changed[p] ?? false,
                  height: 34,
                  radius: 8,
                  fontSize: 11,
                  thumbColor: (v) => v ? kPr : kWr,
                  activeTextColor: (_) => Colors.white,
                  onChanged: (v) {
                    final wasSettled = app.isTagSettled(t);
                    app.setChanged(t, p, v);
                    if (!wasSettled && app.isTagSettled(t)) {
                      HapticFeedback.mediumImpact();
                      celebrate();
                      toast('$t is all settled!');
                    }
                  }),
            ],
        ]), color: kBg, r: 12, p: const EdgeInsets.all(12)),
      ])),
    ])));
  }
}

class CashGivenSheet extends StatefulWidget {
  final String tag, person; final double owed;
  const CashGivenSheet(this.tag, this.person, this.owed, {super.key});
  @override
  State<CashGivenSheet> createState() => _GivenState();
}
class _GivenState extends State<CashGivenSheet> {
  late final c = TextEditingController(text: (app.spOf(widget.tag).given[widget.person] ?? 0) > 0 ? numStr(app.spOf(widget.tag).given[widget.person]!) : '');
  double get v => double.tryParse(c.text) ?? 0.0;
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final chg = v - widget.owed;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.person == 'Me' ? 'How much did you give?' : 'How much did ${widget.person} give?', style: ts(20, w: w7)),
          Text(widget.person == 'Me' ? 'Your share is ${fmt(widget.owed)}' : '${widget.person} owes ${fmt(widget.owed)}', style: ts(13, c: kMut)),
        ])),
        closeBtn(context),
      ]),
      label('Cash received (₱)'),
      TextField(controller: c, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: deco('0.00'), onChanged: (_) => setState(() {})),
      gap(10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        ActionChip(label: Text('Exact', style: ts(12, w: w6, c: kPrText)), backgroundColor: kSel, side: BorderSide(color: kLn),
            onPressed: () { HapticFeedback.lightImpact(); setState(() => c.text = numStr(widget.owed)); }),
        for (final n in [100, 200, 500, 1000])
          ActionChip(label: Text('₱$n', style: ts(12, w: w6, c: kPrText)), backgroundColor: kSel, side: BorderSide(color: kLn),
              onPressed: () { HapticFeedback.lightImpact(); setState(() => c.text = '$n'); }),
      ]),
      if (v > 0) ...[
        gap(12),
        cardBox(
            Text(chg > 0.005 ? 'Change: ${fmt(chg)}'
                : chg >= -0.005 ? 'Exact amount'
                : 'Short by ${fmt(-chg)}', style: ts(14, w: w7, c: chg < -0.005 ? kWr : kInk)),
            color: kSel, r: 14, p: const EdgeInsets.all(12)),
      ],
      gap(14),
      bigBtn('Save', () {
        if (v <= 0) { toast('Enter the amount given'); return; }
        app.setGiven(widget.tag, widget.person, v); Navigator.pop(context);
      }),
    ]);
  }
}

class OwnerSheet extends StatefulWidget {
  final Item item;
  const OwnerSheet(this.item, {super.key});
  @override
  State<OwnerSheet> createState() => _OwnerState();
}
class _OwnerState extends State<OwnerSheet> {
  late List<String> who = (widget.item.who ?? <String>[]).where((p) => app.spOf(widget.item.bucket).people.contains(p)).toList();
  late String mode = who.isEmpty ? 'all' : (who.length == 1 ? 'one' : 'some');
  void pick(String p) => setState(() {
    if (mode == 'all') mode = 'one';
    if (mode == 'one') { who = [p]; } else { if (who.contains(p)) { who.remove(p); } else { who.add(p); } }
  });
  @override
  Widget build(BuildContext context) {
    final it = widget.item, pp = app.spOf(it.bucket).people, P = mode == 'all' ? pp : who;
    Widget opt(String m, String t) => Padding(padding: const EdgeInsets.only(top: 8), child: InkWell(
        onTap: () => setState(() { mode = m; if (m == 'one') who = who.take(1).toList(); }), borderRadius: BorderRadius.circular(14),
        child: Container(width: double.infinity, padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: mode == m ? kSel : kCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: mode == m ? kPr : kLn, width: mode == m ? 2 : 1)),
            child: Text(t, style: ts(14, w: w7)))));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Who ordered this?', style: ts(20, w: w7)), Text('${it.name} · ${fmt(it.amt)}', style: ts(13, c: kMut))])),
        closeBtn(context),
      ]),
      opt('one', 'Only one person'),
      opt('some', 'Shared by some people'),
      opt('all', 'Everyone'),
      label('Charge to'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final p in pp)
          InkWell(onTap: () => pick(p), borderRadius: BorderRadius.circular(22),
              child: Container(padding: const EdgeInsets.fromLTRB(5, 5, 14, 5),
                  decoration: BoxDecoration(
                      color: (mode != 'all' && who.contains(p)) ? kSel : kCard,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: (mode != 'all' && who.contains(p)) ? kPr : kLn, width: (mode != 'all' && who.contains(p)) ? 1.5 : 1)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [dotAv(p, 28, border: false), const SizedBox(width: 8), Text(p, style: ts(13, w: w6))]))),
      ]),
      gap(14),
      cardBox(
          P.isEmpty
              ? Text('Pick at least one person.', style: ts(13))
              : (mode == 'one'
              ? Text('${fmt(it.amt)} → ${P[0]}', style: ts(13, w: w7))
              : Text('${fmt(it.amt)} ÷ ${P.length} = ${fmt(it.amt / P.length)} each', style: ts(13, w: w7))),
          color: kSel, r: 14, p: const EdgeInsets.all(12)),
      gap(14),
      bigBtn('Done', () {
        if (mode != 'all' && who.isEmpty) { toast('Pick at least one person'); return; }
        app.setOwner(it, mode == 'all' ? null : List.of(who)); Navigator.pop(context);
      }),
    ]);
  }
}

class PersonSheet extends StatefulWidget {
  final String tag;
  const PersonSheet(this.tag, {super.key});
  @override
  State<PersonSheet> createState() => _PersonState();
}
class _PersonState extends State<PersonSheet> {
  final c = TextEditingController();
  @override
  void dispose() { c.dispose(); super.dispose(); }
  void add() {
    final v = c.text.trim();
    if (v.isEmpty) return;
    app.addPerson(widget.tag, v); Navigator.pop(context);
  }
  @override
  Widget build(BuildContext context) {
    final cur = app.spOf(widget.tag).people;
    final suggestions = app.allPeople.where((f) => !cur.contains(f)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('Add person', style: ts(20, w: w7)),
        closeBtn(context),
      ]),
      if (suggestions.isNotEmpty) ...[
        label('Saved friends'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final f in suggestions)
            InkWell(
                onTap: () { app.addPerson(widget.tag, f); Navigator.pop(context); },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                    padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
                    decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(20), border: Border.all(color: kLn)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      dotAv(f, 24, border: false),
                      const SizedBox(width: 7),
                      Text(f, style: ts(12, w: w6)),
                    ]))),
        ]),
      ],
      label('Name'),
      TextField(controller: c, autofocus: suggestions.isEmpty, maxLength: 20, textCapitalization: TextCapitalization.words, decoration: deco('e.g. Dormate B'), onSubmitted: (_) => add()),
      gap(8), bigBtn('Add', add),
    ]);
  }
}

class SplitSummarySheet extends StatefulWidget {
  final String tag;
  const SplitSummarySheet(this.tag, {super.key});
  @override
  State<SplitSummarySheet> createState() => _SplitSummaryState();
}
class _SplitSummaryState extends State<SplitSummarySheet> {
  bool includeItems = true;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: app,
      builder: (c, _) {
        final summary = app.formatSplitSummary(widget.tag, includeItems: includeItems);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Split Summary', style: ts(20, w: w7)),
            closeBtn(c),
          ]),
          gap(8),
          cardBox(
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(child: Text('Include itemized lines', style: ts(13, w: w6))),
                Switch(value: includeItems, activeThumbColor: Colors.white, activeTrackColor: kPr, onChanged: (v) => setState(() => includeItems = v)),
              ]),
              color: kBg,
              p: const EdgeInsets.symmetric(horizontal: 12, vertical: 2)),
          gap(8),
          cardBox(
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('GCash / Maya details', style: ts(12, w: w6)),
                  Text(
                      app.hasPaymentDetails
                          ? [if (app.gcashNumber.isNotEmpty) 'GCash: ${app.gcashNumber}', if (app.mayaNumber.isNotEmpty) 'Maya: ${app.mayaNumber}'].join(' · ')
                          : 'Not set',
                      style: ts(11, c: kMut),
                      overflow: TextOverflow.ellipsis),
                ])),
                TextButton(onPressed: () => showSheet(c, const PaymentDetailsSheet()), child: Text(app.hasPaymentDetails ? 'Edit' : '+ Add', style: ts(12, w: w6, c: kPrText))),
              ]),
              color: kBg,
              p: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
          gap(10),
          Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 230),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: kLn)),
              child: SingleChildScrollView(child: SelectableText(summary, style: ts(12)))),
          gap(14),
          Row(children: [
            Expanded(
                child: bigBtn('Copy', () {
                  Clipboard.setData(ClipboardData(text: summary));
                  Navigator.pop(c);
                  toast('Summary copied');
                }, white: true)),
            const SizedBox(width: 10),
            Expanded(
                child: bigBtn('Share', () async {
                  try {
                    await SharePlus.instance.share(ShareParams(text: summary, subject: '${widget.tag} Split Summary'));
                  } catch (_) {
                    Clipboard.setData(ClipboardData(text: summary));
                    toast('Summary copied');
                  }
                })),
          ]),
        ]);
      });
}
