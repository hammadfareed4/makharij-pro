import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// One articulation point (makhraj) and where it sits on the diagram.
///
/// Ids match the backend's `MAKHRAJ_LABELS` (app/tajweed_reference.py), so a
/// [TajweedWordInfo.makhrajId] can be passed straight in. Two more are added
/// here because the backend table only names consonant origins: `jawf` (the
/// open mouth and throat, where the madd letters are carried) and `khayshum`
/// (the nasal cavity, where ghunnah is produced).
class MakhrajPoint {
  final String id;
  final String letters;
  final String english;

  /// Centre on the diagram, as a fraction of its width and height.
  final Offset centre;

  /// Glow radius, as a fraction of the diagram's width.
  final double radius;

  const MakhrajPoint(this.id, this.letters, this.english, this.centre, this.radius);
}

/// All seventeen makharij, positioned on the side view drawn by
/// [_MakhrajPainter]. The diagram faces right: lips on the right, throat on
/// the left.
const Map<String, MakhrajPoint> kMakharij = {
  'jawf': MakhrajPoint('jawf', 'ا و ي', 'Open mouth and throat (madd letters)', Offset(0.70, 0.53), 0.075),
  'aqsal_halq': MakhrajPoint('aqsal_halq', 'ء ه', 'Deepest throat', Offset(0.51, 0.86), 0.035),
  'wasat_al_halq': MakhrajPoint('wasat_al_halq', 'ع ح', 'Middle of the throat', Offset(0.49, 0.71), 0.035),
  'adnal_halq': MakhrajPoint('adnal_halq', 'غ خ', 'Nearest part of the throat', Offset(0.50, 0.57), 0.035),
  'aqsal_lisan_qaf': MakhrajPoint('aqsal_lisan_qaf', 'ق', 'Deepest part of the tongue', Offset(0.56, 0.475), 0.03),
  'aqsal_lisan_kaf': MakhrajPoint('aqsal_lisan_kaf', 'ك', 'Deepest tongue, further forward', Offset(0.615, 0.45), 0.03),
  'wasat_al_lisan': MakhrajPoint('wasat_al_lisan', 'ج ش ي', 'Middle of the tongue', Offset(0.70, 0.445), 0.032),
  'janib_al_lisan': MakhrajPoint('janib_al_lisan', 'ض', 'Side of the tongue', Offset(0.765, 0.47), 0.028),
  'taraf_al_lisan_reh': MakhrajPoint('taraf_al_lisan_reh', 'ر', 'Tongue tip (ra)', Offset(0.795, 0.478), 0.022),
  'taraf_al_lisan_lam': MakhrajPoint('taraf_al_lisan_lam', 'ل', 'Tongue tip against the gums', Offset(0.805, 0.474), 0.022),
  'taraf_al_lisan_noon': MakhrajPoint('taraf_al_lisan_noon', 'ن', 'Tongue tip (nun)', Offset(0.818, 0.478), 0.022),
  'taraf_al_lisan_tdt': MakhrajPoint('taraf_al_lisan_tdt', 'ط د ت', 'Tongue tip and incisor roots', Offset(0.838, 0.488), 0.022),
  'taraf_al_lisan_szs': MakhrajPoint('taraf_al_lisan_szs', 'ص ز س', 'Tongue tip between the incisors', Offset(0.858, 0.522), 0.022),
  'taraf_al_lisan_thdhz': MakhrajPoint('taraf_al_lisan_thdhz', 'ظ ذ ث', 'Tongue tip and incisor tips', Offset(0.874, 0.512), 0.022),
  'batn_ush_shafah': MakhrajPoint('batn_ush_shafah', 'ف', 'Inside of the lower lip', Offset(0.886, 0.556), 0.022),
  'ash_shafatain': MakhrajPoint('ash_shafatain', 'ب م و', 'Both lips', Offset(0.906, 0.545), 0.025),
  'khayshum': MakhrajPoint('khayshum', 'نّ مّ', 'Nasal cavity (ghunnah)', Offset(0.72, 0.375), 0.05),
};

/// A side view of the head with one or more makharij lit up.
///
/// It shows where a sound is *supposed* to come from. It never claims to show
/// where a particular reciter produced it: the recogniser can say which letter
/// it heard, not where in the mouth it was made.
class MakhrajDiagram extends StatefulWidget {
  /// Makhraj ids to light up strongly (see [kMakharij]).
  final Set<String> highlighted;

  /// Makhraj ids the word also passes through, drawn faintly.
  final Set<String> secondary;

  /// Soft palate lowered so air can pass through the nose -- the posture for
  /// ghunnah, ikhfa and iqlab. Raised (the default) for oral sounds.
  final bool velumLowered;

  /// Width of the diagram; it is drawn square.
  final double size;

  /// Gently pulse the highlighted points. Off in tests and screenshots.
  final bool animate;

  const MakhrajDiagram({
    super.key,
    this.highlighted = const {},
    this.secondary = const {},
    this.velumLowered = false,
    this.size = 220,
    this.animate = true,
  });

  @override
  State<MakhrajDiagram> createState() => _MakhrajDiagramState();
}

class _MakhrajDiagramState extends State<MakhrajDiagram> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant MakhrajDiagram oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.animate && _pulse.isAnimating) {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = [
      for (final id in widget.highlighted)
        if (kMakharij[id] != null) kMakharij[id]!.english,
    ];
    return Semantics(
      label: labels.isEmpty ? 'Articulation diagram' : 'Articulation diagram: ${labels.join(', ')}',
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) => CustomPaint(
            painter: _MakhrajPainter(
              highlighted: widget.highlighted,
              secondary: widget.secondary,
              velumLowered: widget.velumLowered,
              pulse: widget.animate ? Curves.easeInOut.transform(_pulse.value) : 1.0,
              outline: AppColors.textMuted,
              skin: AppColors.surfaceAlt,
              cavity: AppColors.primarySurface,
              tongue: AppColors.goldWash,
              tongueLine: AppColors.goldInk,
              teeth: AppColors.surface,
              glow: AppColors.primary,
              faint: AppColors.emerald,
            ),
          ),
        ),
      ),
    );
  }
}

class _MakhrajPainter extends CustomPainter {
  final Set<String> highlighted;
  final Set<String> secondary;
  final bool velumLowered;
  final double pulse;
  final Color outline, skin, cavity, tongue, tongueLine, teeth, glow, faint;

  _MakhrajPainter({
    required this.highlighted,
    required this.secondary,
    required this.velumLowered,
    required this.pulse,
    required this.outline,
    required this.skin,
    required this.cavity,
    required this.tongue,
    required this.tongueLine,
    required this.teeth,
    required this.glow,
    required this.faint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    Offset p(double x, double y) => Offset(x * w, y * h);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, w / 180)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = outline;

    // ── Head profile ──────────────────────────────────────────────────
    final head = Path()
      ..moveTo(p(0.40, 0.02).dx, p(0.40, 0.02).dy);
    _cubic(head, p(0.80, 0.02), p(0.83, 0.20), p(0.83, 0.29));
    _cubic(head, p(0.88, 0.34), p(0.95, 0.38), p(0.91, 0.41)); // nose tip
    _line(head, p(0.855, 0.43));
    _line(head, p(0.865, 0.46));
    _cubic(head, p(0.90, 0.47), p(0.91, 0.50), p(0.905, 0.525)); // upper lip
    _line(head, p(0.885, 0.545)); // mouth corner
    _cubic(head, p(0.91, 0.56), p(0.905, 0.60), p(0.885, 0.615)); // lower lip
    _cubic(head, p(0.86, 0.66), p(0.90, 0.75), p(0.82, 0.78)); // chin
    _cubic(head, p(0.74, 0.80), p(0.66, 0.78), p(0.62, 0.80)); // under the jaw
    _line(head, p(0.66, 1.0));
    _line(head, p(0.32, 1.0));
    _cubic(head, p(0.30, 0.80), p(0.10, 0.70), p(0.08, 0.50));
    _cubic(head, p(0.02, 0.30), p(0.10, 0.02), p(0.40, 0.02));
    head.close();
    canvas.drawPath(head, Paint()..color = skin);
    canvas.drawPath(head, stroke);

    // ── Nasal cavity ──────────────────────────────────────────────────
    final nasal = Path()..moveTo(p(0.85, 0.44).dx, p(0.85, 0.44).dy);
    _cubic(nasal, p(0.84, 0.36), p(0.78, 0.31), p(0.68, 0.31));
    _cubic(nasal, p(0.60, 0.31), p(0.53, 0.34), p(0.47, 0.40));
    _line(nasal, p(0.47, 0.44));
    _cubic(nasal, p(0.52, 0.43), p(0.56, 0.425), p(0.60, 0.43));
    _cubic(nasal, p(0.68, 0.42), p(0.78, 0.43), p(0.85, 0.465));
    nasal.close();
    canvas.drawPath(nasal, Paint()..color = cavity.withValues(alpha: 0.55));

    // ── Mouth and throat cavity (the jawf) ────────────────────────────
    final mouth = Path()..moveTo(p(0.86, 0.47).dx, p(0.86, 0.47).dy);
    _cubic(mouth, p(0.78, 0.435), p(0.66, 0.425), p(0.60, 0.435));
    _cubic(mouth, p(0.54, 0.44), p(0.47, 0.44), p(0.465, 0.50));
    _cubic(mouth, p(0.46, 0.65), p(0.47, 0.80), p(0.49, 0.98));
    _line(mouth, p(0.55, 0.98));
    _line(mouth, p(0.55, 0.72));
    _cubic(mouth, p(0.61, 0.725), p(0.71, 0.665), p(0.79, 0.615));
    _cubic(mouth, p(0.83, 0.59), p(0.86, 0.575), p(0.87, 0.56));
    mouth.close();
    canvas.drawPath(mouth, Paint()..color = cavity.withValues(alpha: 0.35));

    // Hard palate.
    final palate = Path()..moveTo(p(0.86, 0.465).dx, p(0.86, 0.465).dy);
    _cubic(palate, p(0.78, 0.43), p(0.68, 0.42), p(0.60, 0.43));
    canvas.drawPath(palate, stroke);

    // Soft palate (velum) and uvula. Raised, it seals the nose off; lowered,
    // air also escapes through the nose.
    final velum = Path()..moveTo(p(0.60, 0.43).dx, p(0.60, 0.43).dy);
    if (velumLowered) {
      _cubic(velum, p(0.565, 0.445), p(0.545, 0.49), p(0.535, 0.535));
    } else {
      _cubic(velum, p(0.555, 0.425), p(0.505, 0.425), p(0.475, 0.445));
    }
    canvas.drawPath(velum, stroke..strokeWidth = math.max(2.0, w / 110));
    stroke.strokeWidth = math.max(1.2, w / 180);

    // Back wall of the throat.
    final pharynx = Path()..moveTo(p(0.465, 0.38).dx, p(0.465, 0.38).dy);
    _cubic(pharynx, p(0.455, 0.55), p(0.46, 0.78), p(0.48, 0.98));
    canvas.drawPath(pharynx, stroke);

    // Vocal folds and windpipe.
    canvas.drawLine(p(0.49, 0.86), p(0.535, 0.86), stroke);
    canvas.drawLine(p(0.49, 0.875), p(0.50, 0.99), stroke);
    canvas.drawLine(p(0.545, 0.875), p(0.555, 0.99), stroke);

    // ── Tongue ────────────────────────────────────────────────────────
    final tongueShape = Path()..moveTo(p(0.845, 0.525).dx, p(0.845, 0.525).dy);
    _cubic(tongueShape, p(0.80, 0.49), p(0.72, 0.47), p(0.65, 0.475));
    _cubic(tongueShape, p(0.58, 0.485), p(0.545, 0.55), p(0.545, 0.64));
    _line(tongueShape, p(0.55, 0.72));
    _cubic(tongueShape, p(0.61, 0.725), p(0.71, 0.665), p(0.79, 0.615));
    _cubic(tongueShape, p(0.83, 0.59), p(0.855, 0.565), p(0.845, 0.525));
    tongueShape.close();
    canvas.drawPath(tongueShape, Paint()..color = tongue);
    canvas.drawPath(tongueShape, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke.strokeWidth
      ..color = tongueLine);

    // Epiglottis.
    canvas.drawLine(p(0.55, 0.70), p(0.53, 0.655), stroke);

    // ── Teeth ─────────────────────────────────────────────────────────
    final teethFill = Paint()..color = teeth;
    final upper = Path()
      ..moveTo(p(0.862, 0.468).dx, p(0.862, 0.468).dy)
      ..lineTo(p(0.878, 0.47).dx, p(0.878, 0.47).dy)
      ..lineTo(p(0.874, 0.515).dx, p(0.874, 0.515).dy)
      ..lineTo(p(0.865, 0.512).dx, p(0.865, 0.512).dy)
      ..close();
    final lower = Path()
      ..moveTo(p(0.860, 0.558).dx, p(0.860, 0.558).dy)
      ..lineTo(p(0.872, 0.556).dx, p(0.872, 0.556).dy)
      ..lineTo(p(0.876, 0.60).dx, p(0.876, 0.60).dy)
      ..lineTo(p(0.864, 0.602).dx, p(0.864, 0.602).dy)
      ..close();
    for (final tooth in [upper, lower]) {
      canvas.drawPath(tooth, teethFill);
      canvas.drawPath(tooth, stroke);
    }

    // ── Highlights ────────────────────────────────────────────────────
    for (final id in secondary) {
      final point = kMakharij[id];
      if (point == null || highlighted.contains(id)) continue;
      canvas.drawCircle(p(point.centre.dx, point.centre.dy), w * point.radius * 0.55,
          Paint()..color = faint.withValues(alpha: 0.35));
    }
    for (final id in highlighted) {
      final point = kMakharij[id];
      if (point == null) continue;
      final centre = p(point.centre.dx, point.centre.dy);
      final r = w * point.radius * (0.85 + 0.3 * pulse);
      canvas.drawCircle(
        centre,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            glow.withValues(alpha: 0.75),
            glow.withValues(alpha: 0.0),
          ]).createShader(Rect.fromCircle(center: centre, radius: r)),
      );
      canvas.drawCircle(centre, math.max(2.5, w / 70), Paint()..color = glow);
    }
  }

  void _cubic(Path path, Offset c1, Offset c2, Offset end) =>
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);

  void _line(Path path, Offset to) => path.lineTo(to.dx, to.dy);

  @override
  bool shouldRepaint(covariant _MakhrajPainter old) =>
      old.pulse != pulse ||
      old.velumLowered != velumLowered ||
      old.highlighted != highlighted ||
      old.secondary != secondary ||
      old.glow != glow;
}
