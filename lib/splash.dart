part of 'main.dart';

/// Builds Sakto's iconic 👌 OK-hand + golden "S" vector paths inside [size],
/// matched to the silhouette of `assets/icon/sakto_logo_transparent.png`.
({Path hand, Path innerLoop, Path sCurve}) _saktoLogoPaths(Size size) {
  final w = size.width;
  final h = size.height;
  Offset p(double x, double y) => Offset(w * x, h * y);

  // Outer 👌 hand silhouette: circular base + 3 raised fingers
  final hand = Path()
    // Start at thumb-index pinch on left
    ..moveTo(w * 0.39, h * 0.56)
    // Curve up into left raised finger
    ..cubicTo(w * 0.42, h * 0.47, w * 0.37, h * 0.36, w * 0.35, h * 0.28)
    ..cubicTo(w * 0.34, h * 0.23, w * 0.41, h * 0.22, w * 0.43, h * 0.27)
    ..lineTo(w * 0.47, h * 0.42)
    // Center tall finger
    ..cubicTo(w * 0.47, h * 0.34, w * 0.47, h * 0.25, w * 0.49, h * 0.20)
    ..cubicTo(w * 0.51, h * 0.16, w * 0.58, h * 0.17, w * 0.58, h * 0.23)
    ..lineTo(w * 0.57, h * 0.43)
    // Right raised finger
    ..cubicTo(w * 0.60, h * 0.35, w * 0.62, h * 0.28, w * 0.65, h * 0.25)
    ..cubicTo(w * 0.69, h * 0.22, w * 0.74, h * 0.26, w * 0.72, h * 0.32)
    ..cubicTo(w * 0.69, h * 0.41, w * 0.68, h * 0.49, w * 0.68, h * 0.58)
    // Rounded lower palm & thumb-index circle
    ..cubicTo(w * 0.68, h * 0.73, w * 0.57, h * 0.81, w * 0.46, h * 0.78)
    ..cubicTo(w * 0.38, h * 0.76, w * 0.35, h * 0.67, w * 0.39, h * 0.56);

  // Inner 👌 circular opening
  final innerLoop = Path()
    ..addOval(Rect.fromCircle(center: p(0.51, 0.61), radius: w * 0.105));

  // Golden "S" flourish wrapping the left edge of the 👌 circle
  final sCurve = Path()
    ..moveTo(w * 0.41, h * 0.53)
    ..cubicTo(w * 0.34, h * 0.49, w * 0.31, h * 0.55, w * 0.35, h * 0.59)
    ..cubicTo(w * 0.39, h * 0.62, w * 0.44, h * 0.63, w * 0.43, h * 0.70)
    ..cubicTo(w * 0.42, h * 0.76, w * 0.32, h * 0.76, w * 0.31, h * 0.68);

  return (hand: hand, innerLoop: innerLoop, sCurve: sCurve);
}

void _drawMetricStroke(Canvas canvas, Path path, double progress, Paint paint, {Color? sparkColor}) {
  if (progress <= 0.001) return;
  final clamped = progress.clamp(0.0, 1.0);
  for (final metric in path.computeMetrics()) {
    final len = metric.length * clamped;
    if (len <= 0) continue;
    final sub = metric.extractPath(0, len);
    canvas.drawPath(sub, paint);
    if (sparkColor != null && clamped < 0.995) {
      final tangent = metric.getTangentForOffset(len);
      if (tangent != null) {
        canvas.drawCircle(
            tangent.position,
            6.5,
            Paint()
              ..color = sparkColor.withValues(alpha: 0.45)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
        canvas.drawCircle(tangent.position, 2.6, Paint()..color = Colors.white);
      }
    }
  }
}

class _BlueprintGridPainter extends CustomPainter {
  final double opacity;
  final Color lineColor;
  _BlueprintGridPainter({required this.opacity, required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0.005) return;
    final paint = Paint()
      ..color = lineColor.withValues(alpha: 0.06 * opacity)
      ..strokeWidth = 1;
    const step = 36.0;
    for (double x = (size.width % step) / 2; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = (size.height % step) / 2; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BlueprintGridPainter old) => old.opacity != opacity;
}

class _GuideRingsPainter extends CustomPainter {
  final double opacity;
  final double progress;
  _GuideRingsPainter({required this.opacity, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0.005 || progress <= 0.01) return;
    final c = Offset(size.width / 2, size.height / 2);
    final r1 = size.width * 0.34 * progress;
    final r2 = size.width * 0.50 * progress;
    canvas.drawCircle(
        c,
        r1,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.13 * opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
    canvas.drawCircle(
        c,
        r2,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.06 * opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(covariant _GuideRingsPainter old) =>
      old.opacity != opacity || old.progress != progress;
}

class _SaktoVectorPainter extends CustomPainter {
  final double handProgress;
  final double sProgress;
  final double wireOpacity;
  _SaktoVectorPainter({
    required this.handProgress,
    required this.sProgress,
    required this.wireOpacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (wireOpacity <= 0.005) return;
    final paths = _saktoLogoPaths(size);

    final glowHand = Paint()
      ..color = const Color(0xFFB794FF).withValues(alpha: 0.35 * wireOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    final mainHand = Paint()
      ..color = Colors.white.withValues(alpha: wireOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    _drawMetricStroke(canvas, paths.hand, handProgress, glowHand);
    _drawMetricStroke(canvas, paths.hand, handProgress, mainHand, sparkColor: const Color(0xFFB794FF));

    final loopP = ((handProgress - 0.42) / 0.58).clamp(0.0, 1.0);
    _drawMetricStroke(canvas, paths.innerLoop, loopP, mainHand..strokeWidth = 2.0);

    final glowS = Paint()
      ..color = const Color(0xFFFFC20E).withValues(alpha: 0.42 * wireOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    final mainS = Paint()
      ..color = const Color(0xFFFFC20E).withValues(alpha: wireOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    _drawMetricStroke(canvas, paths.sCurve, sProgress, glowS);
    _drawMetricStroke(canvas, paths.sCurve, sProgress, mainS, sparkColor: const Color(0xFFFFD54F));
  }

  @override
  bool shouldRepaint(covariant _SaktoVectorPainter old) =>
      old.handProgress != handProgress || old.sProgress != sProgress || old.wireOpacity != wireOpacity;
}

enum HandMood { idle, counting, password, done }

class _HandRig {
  final double thumb, index, middle, ring, pinky;
  final double okPinch;
  final double splay;
  final double wristAngle;
  final double shock;
  final double doneGlow;
  final double fistLock;
  const _HandRig({
    required this.thumb,
    required this.index,
    required this.middle,
    required this.ring,
    required this.pinky,
    this.okPinch = 0.0,
    this.splay = 0.0,
    this.wristAngle = 0.0,
    this.shock = 0.0,
    this.doneGlow = 0.0,
    this.fistLock = 0.0,
  });

  static double _stagger(double raw, double delay, double span, Curve curve) {
    final v = ((raw - delay) / span).clamp(0.0, 1.0);
    return curve.transform(v);
  }

  /// Smooth per-finger staggered interpolation so you visibly see every finger
  /// move individually (e.g. curling pinky->ring->middle->index->thumb into a fist,
  /// or popping all 5 fingers open in a wave on shock, or unpinching from 👌 OK!).
  static _HandRig lerpStaggered(_HandRig a, _HandRig b, double raw, Curve curve, {bool reverseOrder = false}) {
    double l(double x, double y, double t) => x + (y - x) * t;
    // Per-finger wave offsets (each finger smoothly completes within raw 0..1)
    final d0 = reverseOrder ? 0.24 : 0.00; // index
    final d1 = reverseOrder ? 0.16 : 0.07; // middle
    final d2 = reverseOrder ? 0.08 : 0.14; // ring
    final d3 = reverseOrder ? 0.00 : 0.21; // pinky
    final dThumb = b.fistLock > a.fistLock ? 0.28 : (b.doneGlow > a.doneGlow ? 0.16 : 0.08);
    const span = 0.72;

    final tIdx = _stagger(raw, d0, span, curve);
    final tMid = _stagger(raw, d1, span, curve);
    final tRng = _stagger(raw, d2, span, curve);
    final tPnk = _stagger(raw, d3, span, curve);
    final tThm = _stagger(raw, dThumb, 1.0 - dThumb, curve);
    final tBody = curve.transform(raw.clamp(0.0, 1.0));
    final tPinch = _stagger(raw, b.okPinch > a.okPinch ? 0.18 : 0.0, 0.78, Curves.easeInOutCubic);

    return _HandRig(
      thumb: l(a.thumb, b.thumb, tThm),
      index: l(a.index, b.index, tIdx),
      middle: l(a.middle, b.middle, tMid),
      ring: l(a.ring, b.ring, tRng),
      pinky: l(a.pinky, b.pinky, tPnk),
      okPinch: l(a.okPinch, b.okPinch, tPinch),
      splay: l(a.splay, b.splay, tBody),
      wristAngle: l(a.wristAngle, b.wristAngle, tBody),
      shock: l(a.shock, b.shock, tBody),
      doneGlow: l(a.doneGlow, b.doneGlow, _stagger(raw, 0.22, 0.78, Curves.easeOutCubic)),
      fistLock: l(a.fistLock, b.fistLock, _stagger(raw, 0.35, 0.65, Curves.easeOutBack)),
    );
  }

  /// Sakto's iconic 👌 OK sign — thumb & index pinch a crisp circular O-ring while middle, ring & pinky fan upward
  static const idleOk = _HandRig(
    thumb: 0.45,
    index: 0.45,
    middle: 0.96,
    ring: 1.0,
    pinky: 0.88,
    okPinch: 1.0,
    splay: 0.32,
    wristAngle: 0.0,
  );

  static _HandRig forCount(int count) {
    final c = count <= 0 ? 0 : ((count - 1) % 5) + 1;
    return switch (c) {
      0 => const _HandRig(thumb: 0.0, index: 1.0, middle: 0.0, ring: 0.0, pinky: 0.0, wristAngle: -0.06),
      1 => const _HandRig(thumb: 0.0, index: 1.0, middle: 0.0, ring: 0.0, pinky: 0.0, wristAngle: -0.06),
      2 => const _HandRig(thumb: 0.0, index: 1.0, middle: 1.0, ring: 0.0, pinky: 0.0, splay: 0.32, wristAngle: -0.03),
      3 => const _HandRig(thumb: 0.0, index: 1.0, middle: 1.0, ring: 1.0, pinky: 0.0, splay: 0.28, wristAngle: 0.01),
      4 => const _HandRig(thumb: 0.0, index: 1.0, middle: 1.0, ring: 1.0, pinky: 1.0, splay: 0.24, wristAngle: 0.04),
      _ => const _HandRig(thumb: 1.0, index: 1.0, middle: 1.0, ring: 1.0, pinky: 1.0, splay: 0.42, wristAngle: 0.06),
    };
  }

  /// All 5 fingers visibly pop wide open & splay outward with golden shock rays
  static const shocked = _HandRig(
    thumb: 1.0,
    index: 1.0,
    middle: 1.0,
    ring: 1.0,
    pinky: 1.0,
    splay: 0.95,
    wristAngle: -0.11,
    shock: 1.0,
  );

  /// All 4 fingers tightly curled down + thumb locked firmly across the front of the knuckles
  static const fist = _HandRig(
    thumb: 0.0,
    index: 0.0,
    middle: 0.0,
    ring: 0.0,
    pinky: 0.0,
    wristAngle: 0.02,
    fistLock: 1.0,
  );

  /// Real anatomical 👍 Thumbs-Up: every finger curls smoothly into a fist while the wrist rotates +78° and the thumb swings straight UP!
  static const donePose = _HandRig(
    thumb: 1.0,
    index: 0.0,
    middle: 0.0,
    ring: 0.0,
    pinky: 0.0,
    wristAngle: 1.36,
    doneGlow: 1.0,
  );
}

class _InteractiveHandPainter extends CustomPainter {
  final _HandRig rig;
  final double opacity;
  final double pulse;
  final double sparkT;
  _InteractiveHandPainter({required this.rig, required this.opacity, required this.pulse, required this.sparkT});

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0.005) return;
    final w = size.width;
    final h = size.height;
    final ok = rig.okPinch.clamp(0.0, 1.0);

    final white = Paint()..color = Colors.white.withValues(alpha: opacity)..style = PaintingStyle.fill;
    final fingerStroke = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * (0.072 - ok * 0.012)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final thumbStroke = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * (0.076 - ok * 0.020)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(w * 0.50, h * 0.56);
    final shockShake = rig.shock > 0.05 ? math.sin(pulse * math.pi * 6) * 0.13 * rig.shock : 0.0;
    canvas.rotate(rig.wristAngle + shockShake);
    final sc = 1.0 + rig.shock * 0.10 + rig.doneGlow * 0.07 + math.sin(pulse * math.pi) * 0.045;
    canvas.scale(sc);
    canvas.translate(-w * 0.50, -h * 0.56);

    // Use saveLayer so the 👌 OK ring hole uses true BlendMode.dstOut transparency (grid shows straight through!)
    canvas.saveLayer(Rect.fromLTWH(-w * 0.25, -h * 0.25, w * 1.5, h * 1.5), Paint());

    // Subtle cuff/wrist base (softly fades to lilac on 👍 Thumbs-Up, hides smoothly in 👌 OK ring)
    final wristAlpha = ((1.0 - ok * 1.15) * opacity).clamp(0.0, 1.0);
    if (wristAlpha > 0.02) {
      final wristRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.50, h * 0.742), width: w * 0.21, height: h * 0.088),
        Radius.circular(w * 0.042),
      );
      canvas.drawRRect(
          wristRect,
          Paint()..color = Color.lerp(Colors.white, const Color(0xFFB794FF), rig.doneGlow * 0.85)!.withValues(alpha: wristAlpha));
    }

    // Palm / lower 👌 circular base — morphs cleanly into a perfect circle at (0.500, 0.616) when ok -> 1
    final palmW = w * (0.355 - ok * 0.075);
    final palmH = h * (0.240 + ok * 0.040);
    final palmCenter = Offset(w * 0.500, h * (0.622 - ok * 0.006));
    final palmRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: palmCenter, width: palmW, height: palmH),
      Radius.circular(w * (0.110 + ok * 0.040)),
    );
    canvas.drawRRect(palmRect, white);

    // 4 continuously articulated 2-joint fingers:
    // When ok == 1.0, middle/ring/pinky sit at the EXACT pixel-measured slanted Sakto logo angles (-24°, -10°, +1°),
    // and index + thumb trace the sleek circular left rim of the 👌 ring!
    final specs = [
      (id: 0, bx: 0.365, by: 0.525, len: 0.265, ang: -0.10, okBx: 0.455, okBy: 0.500, okTx: 0.382, okTy: 0.580, ext: rig.index),
      (id: 1, bx: 0.455, by: 0.502, len: 0.295, ang: -0.02, okBx: 0.482, okBy: 0.490, okTx: 0.398, okTy: 0.292, ext: rig.middle),
      (id: 2, bx: 0.545, by: 0.512, len: 0.278, ang: 0.06, okBx: 0.545, okBy: 0.482, okTx: 0.512, okTy: 0.268, ext: rig.ring),
      (id: 3, bx: 0.630, by: 0.542, len: 0.225, ang: 0.14, okBx: 0.606, okBy: 0.512, okTx: 0.610, okTy: 0.298, ext: rig.pinky),
    ];

    for (final f in specs) {
      final bx = w * (f.bx + (f.okBx - f.bx) * ok);
      final by = h * (f.by + (f.okBy - f.by) * ok);
      final spread = f.ang * (1.0 + rig.splay * 0.85);
      final ext = f.ext.clamp(0.0, 1.0);
      final curl = 1.0 - ext;

      // Smooth 2-joint upright/curled finger coordinates
      final seg1 = h * f.len * (0.14 + 0.36 * ext);
      final seg2 = h * f.len * (0.08 + 0.42 * ext);
      final midStraight = Offset(
        bx + math.sin(spread) * seg1,
        by - math.cos(spread) * seg1 + curl * h * 0.032,
      );
      final tipStraight = Offset(
        bx + math.sin(spread) * (seg1 + seg2) * ext,
        by - math.cos(spread) * (seg1 + seg2) * ext + curl * h * 0.082,
      );

      // Blend smoothly into exact Sakto 👌 logo finger geometry as ok -> 1
      Offset ctrl = midStraight;
      Offset tip = tipStraight;
      if (ok > 0.005) {
        if (f.id == 0) {
          // Index curves snugly along upper-left rim of the circular 👌 ring
          ctrl = Offset.lerp(midStraight, Offset(w * 0.388, h * 0.518), ok)!;
          tip = Offset.lerp(tipStraight, Offset(w * f.okTx, h * f.okTy), ok)!;
        } else {
          final okTip = Offset(w * f.okTx, h * f.okTy);
          final okMid = Offset.lerp(Offset(bx, by), okTip, 0.52)!;
          ctrl = Offset.lerp(midStraight, okMid, ok)!;
          tip = Offset.lerp(tipStraight, okTip, ok)!;
        }
      }

      // Soft crease shadow for curled fingers (only when not in 👌 OK)
      final creaseAlpha = ((curl - 0.15) / 0.85).clamp(0.0, 1.0) * (1.0 - ok);
      if (creaseAlpha > 0.01) {
        final shadowPath = Path()
          ..moveTo(bx, by + h * 0.010)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy + h * 0.010, tip.dx, tip.dy + h * 0.012);
        canvas.drawPath(
            shadowPath,
            Paint()
              ..color = const Color(0xFF2B175A).withValues(alpha: 0.28 * creaseAlpha * opacity)
              ..style = PaintingStyle.stroke
              ..strokeWidth = w * 0.088
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round);
      }

      final fingerPath = Path()
        ..moveTo(bx, by)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy);
      canvas.drawPath(fingerPath, fingerStroke);

      // Golden tip sparkle when counting finger pops up
      if (ext > 0.85 && sparkT > 0.05 && rig.shock < 0.2 && ok < 0.2 && rig.doneGlow < 0.2) {
        final spAlpha = (math.sin(sparkT * math.pi) * 0.92 * opacity).clamp(0.0, 1.0);
        canvas.drawCircle(
            Offset(tip.dx, tip.dy - h * 0.062),
            w * 0.020 * (0.65 + 0.35 * sparkT),
            Paint()..color = const Color(0xFFFFC20E).withValues(alpha: spAlpha));
      }
    }

    // Continuous curved thumb:
    // - ok == 1.0      -> curves smoothly along bottom-left rim of the circular 👌 ring to pinch index tip
    // - thumb == 0.0   -> sweeps horizontally across all 4 curled knuckles (closed fist ✊)
    // - thumb == 1.0   -> swings wide out left (points straight UP when wristAngle == +78° for 👍 Thumbs-Up!)
    final tExt = rig.thumb.clamp(0.0, 1.0);
    final tBase = Offset(w * (0.355 + ok * 0.075), h * (0.640 + ok * 0.085));
    final fistCtrl = Offset(w * 0.445, h * 0.585);
    final fistTip = Offset(w * 0.555, h * 0.592);
    final openCtrl = Offset(w * (0.268 - rig.doneGlow * 0.022), h * (0.582 - rig.doneGlow * 0.028));
    final openTip = Offset(w * (0.178 - rig.doneGlow * 0.036), h * (0.488 - rig.doneGlow * 0.035));

    var tCtrl = Offset.lerp(fistCtrl, openCtrl, tExt)!;
    var tTip = Offset.lerp(fistTip, openTip, tExt)!;
    if (ok > 0.005) {
      tCtrl = Offset.lerp(tCtrl, Offset(w * 0.376, h * 0.678), ok)!;
      tTip = Offset.lerp(tTip, Offset(w * 0.382, h * 0.618), ok)!;
    }

    final thumbPath = Path()
      ..moveTo(tBase.dx, tBase.dy)
      ..quadraticBezierTo(tCtrl.dx, tCtrl.dy, tTip.dx, tTip.dy);

    final thumbShadow = ((0.55 - tExt) / 0.55).clamp(0.0, 1.0) * (1.0 - ok);
    if (thumbShadow > 0.01) {
      canvas.save();
      canvas.translate(0, h * 0.016);
      canvas.drawPath(
          thumbPath,
          Paint()
            ..color = const Color(0xFF2B175A).withValues(alpha: 0.28 * thumbShadow * opacity)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.092
            ..strokeCap = StrokeCap.round);
      canvas.restore();
    }
    canvas.drawPath(thumbPath, thumbStroke);

    // True transparent circular cutout for the 👌 OK ring (grid & gradient shine cleanly right through!)
    if (ok > 0.05) {
      final holeR = w * 0.090 * Curves.easeOutCubic.transform(ok);
      canvas.drawCircle(
          Offset(w * 0.498, h * 0.616),
          holeR,
          Paint()..blendMode = BlendMode.dstOut);
    }

    canvas.restore(); // end saveLayer

    // Golden shock rays radiating around fingertips on password focus
    if (rig.shock > 0.06) {
      final rayPaint = Paint()
        ..color = const Color(0xFFFFC20E).withValues(alpha: rig.shock * opacity)
        ..strokeWidth = w * 0.024
        ..strokeCap = StrokeCap.round;
      const angles = [-2.42, -2.00, -1.57, -1.14, -0.72];
      final center = Offset(w * 0.50, h * 0.42);
      for (final a in angles) {
        final r0 = w * (0.35 + 0.03 * rig.shock);
        final r1 = w * (0.45 + 0.05 * rig.shock);
        canvas.drawLine(
          center + Offset(math.cos(a) * r0, math.sin(a) * r0),
          center + Offset(math.cos(a) * r1, math.sin(a) * r1),
          rayPaint,
        );
      }
    }

    // Golden privacy lock badge smoothly popping on tight fist
    if (rig.fistLock > 0.35) {
      final a = ((rig.fistLock - 0.35) / 0.65).clamp(0.0, 1.0) * opacity;
      final badgeC = Offset(w * 0.675, h * 0.445);
      canvas.drawCircle(badgeC, w * 0.068 * a, Paint()..color = const Color(0xFFFFC20E).withValues(alpha: a));
      final lockP = Paint()
        ..color = const Color(0xFF1B1630).withValues(alpha: a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.016
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(Rect.fromCircle(center: badgeC + Offset(0, -w * 0.012), radius: w * 0.020), math.pi, math.pi, false, lockP);
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: badgeC + Offset(0, w * 0.015), width: w * 0.052, height: w * 0.040), Radius.circular(w * 0.01)),
          Paint()..color = const Color(0xFF1B1630).withValues(alpha: a));
    }

    canvas.restore();

    // Celebratory golden + lilac rays in upright coordinates around the 👍 Thumbs-Up!
    if (rig.doneGlow > 0.20) {
      final a = ((rig.doneGlow - 0.20) / 0.80).clamp(0.0, 1.0) * opacity;
      const angles = [-2.55, -2.05, -1.57, -1.09, -0.59, -0.15];
      final center = Offset(w * 0.50, h * 0.33);
      for (var i = 0; i < angles.length; i++) {
        final ang = angles[i];
        final col = i.isEven ? const Color(0xFFFFC20E) : const Color(0xFFB794FF);
        final r0 = w * (0.20 + sparkT * 0.06);
        final r1 = w * (0.31 + sparkT * 0.11);
        canvas.drawLine(
          center + Offset(math.cos(ang) * r0, math.sin(ang) * r0),
          center + Offset(math.cos(ang) * r1, math.sin(ang) * r1),
          Paint()
            ..color = col.withValues(alpha: a)
            ..strokeWidth = w * 0.024
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _InteractiveHandPainter old) => true;
}

/// Interactive animated Sakto logo with ONE continuous per-finger staggered hand rig:
/// Always rendered as the live articulated hand (zero static PNG swap!) so every
/// transition between 👌 OK, Counting (1..5), 😱 Shocked (all 5 fingers pop open!),
/// ✊ Tight Fist, back to 👌 OK, and 👍 Thumbs-Up is 100% physically visible and smooth.
class AnimatedSaktoLogo extends StatefulWidget {
  final double size;
  final bool interactive;
  final HandMood mood;
  final int count;
  final int keystrokeSeq;
  const AnimatedSaktoLogo({
    super.key,
    this.size = 138,
    this.interactive = true,
    this.mood = HandMood.idle,
    this.count = 0,
    this.keystrokeSeq = 0,
  });
  @override
  State<AnimatedSaktoLogo> createState() => _AnimatedSaktoLogoState();
}

class _AnimatedSaktoLogoState extends State<AnimatedSaktoLogo> with TickerProviderStateMixin {
  late final _introC = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();
  late final _poseC = AnimationController(vsync: this, duration: const Duration(milliseconds: 560), value: 1.0);
  late final _pulseC = AnimationController(vsync: this, duration: const Duration(milliseconds: 360));
  Timer? _shockTimer;

  _HandRig _fromRig = _HandRig.idleOk;
  _HandRig _toRig = _HandRig.idleOk;
  Curve _poseCurve = Curves.easeInOutCubic;
  bool _reverseStagger = false;

  @override
  void initState() {
    super.initState();
    if (widget.mood != HandMood.idle) {
      _toRig = _targetFor(widget.mood, widget.count, shocked: false);
      _fromRig = _toRig;
      _poseC.value = 1.0;
    }
  }

  _HandRig _targetFor(HandMood mood, int count, {required bool shocked}) => switch (mood) {
        HandMood.idle => _HandRig.idleOk,
        HandMood.counting => _HandRig.forCount(count),
        HandMood.password => shocked ? _HandRig.shocked : _HandRig.fist,
        HandMood.done => _HandRig.donePose,
      };

  void _animateTo(_HandRig target, {int ms = 520, Curve curve = Curves.easeInOutCubic, bool reverseOrder = false}) {
    _fromRig = _HandRig.lerpStaggered(_fromRig, _toRig, _poseC.value, _poseCurve, reverseOrder: _reverseStagger);
    _toRig = target;
    _poseCurve = curve;
    _reverseStagger = reverseOrder;
    _poseC.duration = Duration(milliseconds: ms);
    _poseC.forward(from: 0.0);
  }

  @override
  void didUpdateWidget(covariant AnimatedSaktoLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    final moodChanged = oldWidget.mood != widget.mood;
    final countChanged = oldWidget.count != widget.count;
    final typed = oldWidget.keystrokeSeq != widget.keystrokeSeq;

    if (moodChanged) {
      _shockTimer?.cancel();
      if (widget.mood == HandMood.idle) {
        // Abandoned typing -> visibly uncurl middle/ring/pinky & pinch thumb+index back into 👌 OK!
        _animateTo(_HandRig.idleOk, ms: 620, curve: Curves.easeOutCubic, reverseOrder: false);
      } else if (widget.mood == HandMood.password) {
        // 1) All 5 fingers visibly burst wide open in a rapid shocked wave!
        HapticFeedback.lightImpact();
        _animateTo(_HandRig.shocked, ms: 340, curve: Curves.easeOutBack, reverseOrder: false);
        _pulseC.duration = const Duration(milliseconds: 420);
        _pulseC.forward(from: 0.0);
        // 2) Then visibly curl pinky->ring->middle->index->thumb into a tight ✊ Fist!
        _shockTimer = Timer(const Duration(milliseconds: 520), () {
          if (!mounted || widget.mood != HandMood.password) return;
          _animateTo(_HandRig.fist, ms: 520, curve: Curves.easeInOutCubic, reverseOrder: true);
          _pulseC.duration = const Duration(milliseconds: 340);
          _pulseC.forward(from: 0.0);
        });
      } else if (widget.mood == HandMood.done) {
        // Visibly curl any raised fingers (pinky->index), rotate wrist, and swing thumb straight UP into 👍!
        HapticFeedback.mediumImpact();
        _animateTo(_HandRig.donePose, ms: 580, curve: Curves.easeOutBack, reverseOrder: true);
        _pulseC.duration = const Duration(milliseconds: 820);
        _pulseC.forward(from: 0.0);
      } else if (widget.mood == HandMood.counting) {
        // Visibly unpinch 👌 OK and curl extra fingers into the counting pose!
        _animateTo(_HandRig.forCount(widget.count), ms: 560, curve: Curves.easeOutCubic, reverseOrder: true);
        _pulseC.duration = const Duration(milliseconds: 340);
        _pulseC.forward(from: 0.0);
      }
    } else if (widget.mood == HandMood.counting && (countChanged || typed)) {
      _animateTo(_HandRig.forCount(widget.count), ms: 340, curve: Curves.easeOutBack, reverseOrder: false);
      _pulseC.duration = const Duration(milliseconds: 300);
      _pulseC.forward(from: 0.0);
    } else if (widget.mood == HandMood.password && typed) {
      if (_shockTimer?.isActive ?? false) {
        _shockTimer?.cancel();
        _animateTo(_HandRig.fist, ms: 440, curve: Curves.easeInOutCubic, reverseOrder: true);
      }
      _pulseC.duration = const Duration(milliseconds: 240);
      _pulseC.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _shockTimer?.cancel();
    _introC.dispose();
    _poseC.dispose();
    _pulseC.dispose();
    super.dispose();
  }

  void replay() {
    HapticFeedback.lightImpact();
    if (widget.mood == HandMood.idle) {
      _introC.forward(from: 0.0);
    } else {
      _pulseC.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final goldWordmark = Image.asset('assets/icon/sakto_gold_wordmark.png', width: widget.size, height: widget.size, fit: BoxFit.contain);
    final logo = AnimatedBuilder(
        animation: Listenable.merge([_introC, _poseC, _pulseC]),
        builder: (_, child) {
          final t = _introC.value;
          final handP = Curves.easeInOutCubic.transform((t / 0.56).clamp(0.0, 1.0));
          final sP = Curves.easeOutCubic.transform(((t - 0.22) / 0.42).clamp(0.0, 1.0));
          final fillOpacity = Curves.easeOutCubic.transform(((t - 0.46) / 0.34).clamp(0.0, 1.0));
          final wireOpacity = t < 0.56 ? 1.0 : (1.0 - ((t - 0.56) / 0.32).clamp(0.0, 1.0));
          final popScale = t < 0.52
              ? 0.94 + 0.06 * (t / 0.52)
              : 1.0 + math.sin(((t - 0.52) / 0.48).clamp(0.0, 1.0) * math.pi) * 0.045;

          final rig = _HandRig.lerpStaggered(_fromRig, _toRig, _poseC.value, _poseCurve, reverseOrder: _reverseStagger);
          final goldAlpha = (((rig.okPinch - 0.65) / 0.35).clamp(0.0, 1.0) * fillOpacity).clamp(0.0, 1.0);

          return SizedBox(
              width: widget.size,
              height: widget.size,
              child: Transform.scale(
                  scale: popScale,
                  child: Stack(alignment: Alignment.center, children: [
                    if (wireOpacity > 0.01 && widget.mood == HandMood.idle)
                      CustomPaint(
                          size: Size.square(widget.size),
                          painter: _SaktoVectorPainter(handProgress: handP, sProgress: sP, wireOpacity: wireOpacity)),
                    if (fillOpacity > 0.01)
                      CustomPaint(
                          size: Size.square(widget.size),
                          painter: _InteractiveHandPainter(
                              rig: rig,
                              opacity: fillOpacity,
                              pulse: _pulseC.value,
                              sparkT: Curves.easeOutCubic.transform(_pulseC.value))),
                    if (goldAlpha > 0.01)
                      Opacity(opacity: goldAlpha, child: child),
                  ])));
        },
        child: goldWordmark);
    if (!widget.interactive) return logo;
    return ScaleTap(scale: 0.93, onTap: replay, child: logo);
  }
}

/// Full-screen cinematic launch splash inspired by modern Flutter fintech intros:
/// blueprint grid -> vector 👌 + gold S stroke draw -> solid logo fill & wordmark -> portal zoom reveal.
class SaktoSplashOverlay extends StatefulWidget {
  final VoidCallback onFinished;
  const SaktoSplashOverlay({super.key, required this.onFinished});
  @override
  State<SaktoSplashOverlay> createState() => _SaktoSplashState();
}

class _SaktoSplashState extends State<SaktoSplashOverlay> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2450))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onFinished();
    })
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const logoDim = 216.0;
    final logoImg = Image.asset('assets/icon/sakto_logo_transparent.png', width: logoDim, height: logoDim, fit: BoxFit.contain);
    return AnimatedBuilder(
        animation: _c,
        builder: (_, _) {
          final t = _c.value;
          // Phase timings
          final gridIn = Curves.easeOut.transform((t / 0.16).clamp(0.0, 1.0));
          final ringP = Curves.easeOutCubic.transform((t / 0.34).clamp(0.0, 1.0));
          final handP = Curves.easeInOutCubic.transform(((t - 0.06) / 0.40).clamp(0.0, 1.0));
          final sP = Curves.easeOutCubic.transform(((t - 0.22) / 0.30).clamp(0.0, 1.0));
          final fillIn = Curves.easeOutCubic.transform(((t - 0.46) / 0.20).clamp(0.0, 1.0));
          final wireFade = t < 0.52 ? 1.0 : (1.0 - ((t - 0.52) / 0.18).clamp(0.0, 1.0));
          final textIn = Curves.easeOutCubic.transform(((t - 0.50) / 0.20).clamp(0.0, 1.0));
          final zoomT = Curves.easeInExpo.transform(((t - 0.78) / 0.22).clamp(0.0, 1.0));
          final bgOpacity = (1.0 - Curves.easeInCubic.transform(((t - 0.82) / 0.18).clamp(0.0, 1.0))).clamp(0.0, 1.0);
          final logoScale = (0.92 + 0.08 * fillIn) * (1.0 + zoomT * 11.5);
          final logoOpacity = (1.0 - Curves.easeIn.transform(((t - 0.86) / 0.14).clamp(0.0, 1.0))).clamp(0.0, 1.0);
          final textOpacity = (textIn * (1.0 - Curves.easeOut.transform(((t - 0.76) / 0.10).clamp(0.0, 1.0)))).clamp(0.0, 1.0);
          final gridOpacity = gridIn * (1.0 - zoomT);

          return IgnorePointer(
              ignoring: t > 0.84,
              child: Opacity(
                  opacity: bgOpacity,
                  child: Material(
                      color: const Color(0xFF0E0A1D),
                      child: Stack(fit: StackFit.expand, children: [
                        // Subtle ambient plum radial glow
                        DecoratedBox(
                            decoration: BoxDecoration(
                                gradient: RadialGradient(
                                    center: Alignment.center,
                                    radius: 0.75 + zoomT * 0.6,
                                    colors: [
                                      const Color(0xFF7B4DEB).withValues(alpha: 0.28 + fillIn * 0.16),
                                      const Color(0xFF0E0A1D),
                                    ]))),
                        // Architectural blueprint grid
                        CustomPaint(
                            painter: _BlueprintGridPainter(
                                opacity: gridOpacity,
                                lineColor: Colors.white)),
                        // Center animated logo + concentric rings + wordmark
                        Center(
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Stack(alignment: Alignment.center, children: [
                                CustomPaint(
                                    size: const Size.square(280),
                                    painter: _GuideRingsPainter(opacity: gridOpacity, progress: ringP)),
                                Opacity(
                                    opacity: logoOpacity,
                                    child: Transform.scale(
                                        scale: logoScale,
                                        child: SizedBox(
                                            width: logoDim,
                                            height: logoDim,
                                            child: Stack(alignment: Alignment.center, children: [
                                              CustomPaint(
                                                  size: const Size.square(logoDim),
                                                  painter: _SaktoVectorPainter(
                                                      handProgress: handP,
                                                      sProgress: sP,
                                                      wireOpacity: wireFade)),
                                              Opacity(opacity: fillIn, child: logoImg),
                                            ])))),
                              ]),
                              const SizedBox(height: 6),
                              Opacity(
                                  opacity: textOpacity,
                                  child: Transform.translate(
                                      offset: Offset(0, 14 * (1.0 - textIn)),
                                      child: Column(children: [
                                        Text('SAKTO', style: ts(26, w: w7, c: Colors.white, ls: 6.0)),
                                        const SizedBox(height: 10),
                                        Container(
                                            width: 44 * textIn,
                                            height: 3,
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(99),
                                              gradient: const LinearGradient(colors: [Color(0xFF9B6BFF), Color(0xFFFFC20E)]),
                                            )),
                                      ]))),
                            ])),
                      ]))));
        });
  }
}

/// Captures the global center of a button before triggering the auth reveal wipe.
Offset? _lastAuthOrigin;
bool _pendingHomeWave = false;
bool _pendingShellWave = false;
Future<void> Function()? _landingDoneTrigger;
Future<void> Function(Offset? origin, Future<void> Function() onCovered)? _authRevealRunner;

bool consumeHomeWave() {
  final v = _pendingHomeWave;
  _pendingHomeWave = false;
  return v;
}

bool consumeShellWave() {
  final v = _pendingShellWave;
  _pendingShellWave = false;
  return v;
}

Future<void> playAuthReveal(Future<void> Function() onCovered, {Offset? origin}) async {
  final runner = _authRevealRunner;
  final pt = origin ?? _lastAuthOrigin;
  _lastAuthOrigin = null;
  if (runner == null) {
    await onCovered();
    return;
  }
  final doneAnim = _landingDoneTrigger;
  if (doneAnim != null) {
    await doneAnim();
  }
  await runner(pt, onCovered);
}

/// Morphing primary button that shrinks smoothly into a circular loading pill
/// when [loading] is true, matching modern fintech auth transitions.
class MorphAuthButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback? onTap;
  final Color? color;
  const MorphAuthButton({super.key, required this.label, required this.loading, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    final bg = color ?? kPr;
    return LayoutBuilder(
        builder: (ctx, box) => Center(
            child: ScaleTap(
                scale: 0.965,
                haptic: true,
                onTap: loading
                    ? null
                    : () {
                        final rb = ctx.findRenderObject() as RenderBox?;
                        if (rb != null && rb.hasSize) {
                          _lastAuthOrigin = rb.localToGlobal(rb.size.center(Offset.zero));
                        }
                        onTap?.call();
                      },
                child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    width: loading ? 50 : box.maxWidth,
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(loading ? 25 : 16),
                      boxShadow: [
                        BoxShadow(color: bg.withValues(alpha: isDark ? 0.34 : 0.26), blurRadius: 16, offset: const Offset(0, 6)),
                      ],
                    ),
                    child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: loading
                            ? const SizedBox(
                                key: ValueKey('spin'),
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                            : Text(label, key: ValueKey(label), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(15, w: w7, c: Colors.white)))))));
  }
}

/// Full-screen radial color-expansion wipe that bursts from the auth button in
/// Sakto's exact Home header plum gradient, swaps into Home underneath while
/// covered, and gently melts into the Home header as Home's sheet rises up.
class AuthRevealHost extends StatefulWidget {
  final Widget child;
  const AuthRevealHost({super.key, required this.child});
  @override
  State<AuthRevealHost> createState() => _AuthRevealHostState();
}

class _AuthRevealHostState extends State<AuthRevealHost> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 820));
  bool _active = false;
  Offset? _origin;

  @override
  void initState() {
    super.initState();
    _authRevealRunner = _run;
  }

  @override
  void dispose() {
    if (_authRevealRunner == _run) _authRevealRunner = null;
    _c.dispose();
    super.dispose();
  }

  Future<void> _run(Offset? origin, Future<void> Function() onCovered) async {
    if (!mounted) {
      await onCovered();
      return;
    }
    setState(() {
      _active = true;
      _origin = origin;
    });
    // Phase 1: expand purple circle from button to take over the whole screen (0.0 -> 0.82)
    await _c.animateTo(0.82, duration: const Duration(milliseconds: 420), curve: Curves.easeInOutCubic);
    // Flag Home & Shell to launch the slow staggered fly-up wave over the purple backdrop
    _pendingHomeWave = true;
    _pendingShellWave = true;
    await onCovered();
    if (!mounted) return;
    // Wait one frame so HomePage paints its matching purple canvas cleanly underneath
    await Future<void>.delayed(const Duration(milliseconds: 16));
    if (!mounted) return;
    // Phase 2: ultra-seamless handoff onto HomePage's identical purple canvas so every fly-up element is 100% visible
    await _c.animateTo(1.0, duration: const Duration(milliseconds: 90), curve: Curves.easeOut);
    if (mounted) {
      setState(() => _active = false);
      _c.value = 0.0;
    }
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        widget.child,
        if (_active)
          Positioned.fill(
              child: IgnorePointer(
                  child: AnimatedBuilder(
                      animation: _c,
                      builder: (ctx, _) {
                        final size = MediaQuery.of(ctx).size;
                        final origin = _origin ?? Offset(size.width / 2, size.height * 0.74);
                        final t = _c.value;
                        final expandT = (t / 0.82).clamp(0.0, 1.0);
                        final fadeOut = t <= 0.82 ? 1.0 : (1.0 - ((t - 0.82) / 0.18).clamp(0.0, 1.0));
                        final maxR = math.sqrt(size.width * size.width + size.height * size.height) * 1.08;
                        final radius = 25.0 + (maxR - 25.0) * expandT;
                        return Opacity(
                            opacity: fadeOut,
                            child: ClipPath(
                                clipper: _CircleRevealClipper(origin, radius),
                                child: DecoratedBox(
                                    decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            stops: const [0.0, 0.32, 0.55],
                                            colors: isDark
                                                ? const [Color(0xFF281652), Color(0xFF42238A), Color(0xFF4B2896)]
                                                : const [Color(0xFF683AE0), Color(0xFF7B4DEB), Color(0xFF8A5CF2)])))));
                      }))),
      ]);
}

class _CircleRevealClipper extends CustomClipper<Path> {
  final Offset center;
  final double radius;
  _CircleRevealClipper(this.center, this.radius);

  @override
  Path getClip(Size size) => Path()..addOval(Rect.fromCircle(center: center, radius: radius));

  @override
  bool shouldReclip(covariant _CircleRevealClipper old) => old.radius != radius || old.center != center;
}
