import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../data/makharij.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';

/// What the head in profile shows.
///
/// [letter] lights the makhraj of one letter (or cycles through several); the
/// others act out a rule: where the sound goes and what moves.
enum MakhrajScene { areas, letter, qalqalah, madd, ghunnah, ikhfa, idgham, iqlab, izhar }

extension MakhrajSceneCaption on MakhrajScene {
  /// One line under the drawing. [letter] has none: the screen names the makhraj.
  String get caption => switch (this) {
        MakhrajScene.areas => 'Five areas; the throat in three.',
        MakhrajScene.letter => '',
        MakhrajScene.qalqalah => 'A small bounce as the letter is released.',
        MakhrajScene.madd => 'The voice runs on through the open mouth.',
        MakhrajScene.ghunnah => 'The sound leaves through the nose.',
        MakhrajScene.ikhfa => 'The tongue does not quite touch; the noon is hidden in the nose.',
        MakhrajScene.idgham => 'The noon merges into the letter after it.',
        MakhrajScene.iqlab => 'Noon turns to meem; the lips close.',
        MakhrajScene.izhar => 'The noon is said clearly, then the throat letter, with no ghunnah.',
      };

  /// The scene for a lesson item's `rule`, or null when the rule has none.
  static MakhrajScene? forRule(String? rule) => switch (rule) {
        'madd' => MakhrajScene.madd,
        'ghunnah' => MakhrajScene.ghunnah,
        'qalqalah' => MakhrajScene.qalqalah,
        'ikhfa' => MakhrajScene.ikhfa,
        'idgham' => MakhrajScene.idgham,
        'iqlab' => MakhrajScene.iqlab,
        'izhar' => MakhrajScene.izhar,
        _ => null,
      };
}

/// A Tajweed diagram of the head in profile, facing left (the way Arabic is
/// read), with the five areas where letters are made: the jawf (the open
/// mouth), the throat in three bands, the tongue, the lips and the nose.
///
/// It is drawn on the launch screen's geometry (`MakharijLaunch`) and animates
/// on its own ticker. With animations turned off in the system it shows one
/// still, representative frame. [counts], for madd and ghunnah, adds a row of
/// beats that fills as the sound is held; [legend] names the five areas.
class MakhrajHead extends StatefulWidget {
  final MakhrajScene scene;

  /// Makhraj ids (see `makharij`) for [MakhrajScene.letter]. Several are
  /// shown in turn, a few seconds each.
  final List<String> makhraj;
  final int? counts;
  final bool legend;
  const MakhrajHead({super.key, required this.scene, this.makhraj = const [], this.counts, this.legend = false});

  @override
  State<MakhrajHead> createState() => _MakhrajHeadState();
}

class _MakhrajHeadState extends State<MakhrajHead> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<double> _t = ValueNotifier(0);
  Duration _base = Duration.zero;
  Duration _last = Duration.zero;
  bool _still = false;

  void _tick(Duration elapsed) {
    _last = elapsed;
    _t.value = (elapsed - _base).inMicroseconds / 1e6;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still == _still && (_ticker.isActive || still)) return;
    _still = still;
    if (still) {
      _ticker.stop();
      _t.value = _stillTime(widget.scene);
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(MakhrajHead old) {
    super.didUpdateWidget(old);
    if (old.scene != widget.scene || !listEquals(old.makhraj, widget.makhraj) || old.counts != widget.counts) {
      // A new scene starts from its beginning.
      _base = _last;
      _t.value = _still ? _stillTime(widget.scene) : 0;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final palette = dark ? MakhrajPalette.dark : MakhrajPalette.light;
    final makhraj = [for (final id in widget.makhraj) if (makharij[id] != null) makharij[id]!];
    final head = AspectRatio(
      aspectRatio: MakhrajHeadPainter.box.width / MakhrajHeadPainter.box.height,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: MakhrajHeadPainter(
            scene: widget.scene,
            makhraj: makhraj,
            time: _t,
            palette: palette,
            still: _still,
          ),
        ),
      ),
    );
    final counts = widget.counts;
    return Semantics(
      image: true,
      label: _semantics(makhraj),
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: head),
            if (counts != null && counts > 0) ...[
              const SizedBox(height: 12),
              ValueListenableBuilder<double>(
                valueListenable: _t,
                builder: (context, t, _) => _CountRow(
                  counts: counts,
                  fill: [
                    for (var i = 0; i < counts; i++)
                      _still ? 1.0 : MakhrajHeadPainter.countFill(widget.scene, counts, t, i),
                  ],
                  colour: widget.scene == MakhrajScene.ghunnah ? palette.khayshum : palette.jawf,
                ),
              ),
            ],
            if (widget.legend) ...[
              const SizedBox(height: 12),
              ValueListenableBuilder<double>(
                valueListenable: _t,
                builder: (context, t, _) => _Legend(
                  palette: palette,
                  current: widget.scene == MakhrajScene.areas && !_still ? MakhrajHeadPainter.currentArea(t) : null,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _semantics(List<Makhraj> makhraj) {
    if (widget.scene == MakhrajScene.letter && makhraj.isNotEmpty) {
      return 'Diagram of the head: ${makhraj.map((m) => m.name.toLowerCase()).join(', then ')}';
    }
    return 'Diagram of the head. ${widget.scene.caption}';
  }

  static double _stillTime(MakhrajScene scene) => switch (scene) {
        MakhrajScene.areas => 0,
        MakhrajScene.letter => 0.3,
        MakhrajScene.qalqalah => 0.25,
        MakhrajScene.madd => 2,
        MakhrajScene.ghunnah => 0.6,
        MakhrajScene.ikhfa => 1,
        MakhrajScene.idgham => 0.62 * 2.8,
        MakhrajScene.iqlab => 0.6 * 2.4,
        MakhrajScene.izhar => 0.2 * 2.6,
      };
}

class _CountRow extends StatelessWidget {
  final int counts;
  final List<double> fill;
  final Color colour;
  const _CountRow({required this.counts, required this.fill, required this.colour});

  @override
  Widget build(BuildContext context) {
    final held = fill.where((f) => f >= 0.5).length;
    return Row(
      children: [
        Text('Hold for $counts counts', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.textSecondary)),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            children: [
              for (var i = 0; i < counts; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: SizedBox(
                      height: 6,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(color: AppColors.border),
                          FractionallySizedBox(
                            alignment: AlignmentDirectional.centerStart,
                            widthFactor: fill[i].clamp(0.0, 1.0),
                            child: ColoredBox(color: colour),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 16,
          child: Text('$held', textAlign: TextAlign.end, style: AppTypography.numeric(fontSize: 14, color: AppColors.textPrimary)),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  final MakhrajPalette palette;
  final MakhrajArea? current;
  const _Legend({required this.palette, required this.current});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 14,
      runSpacing: 6,
      children: [
        for (final (area, name) in makhrajLegend)
          Builder(builder: (context) {
            final colour = palette.of(area);
            final on = current != null && _sameArea(current!, area);
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: on ? 11 : 8,
                  height: on ? 11 : 8,
                  decoration: BoxDecoration(
                    color: colour,
                    shape: BoxShape.circle,
                    boxShadow: on ? [BoxShadow(color: colour.withValues(alpha: 0.6), blurRadius: 8)] : null,
                  ),
                ),
                const SizedBox(width: 6),
                Text(name, style: style?.copyWith(color: on ? AppColors.textPrimary : AppColors.textSecondary)),
              ],
            );
          }),
      ],
    );
  }

  static bool _sameArea(MakhrajArea a, MakhrajArea b) => a == b || (_isHalq(a) && _isHalq(b));
}

bool _isHalq(MakhrajArea a) => a == MakhrajArea.halqDeep || a == MakhrajArea.halqMiddle || a == MakhrajArea.halqNear;

/// The diagram's colours: one per area, its own set in each theme.
///
/// These are a legend's colours, not brand or Tajweed-rule colours: five
/// areas need five hues that tell apart at a glance, in both themes.
class MakhrajPalette {
  final Color skin;
  final Color line;
  final double lineOpacity;
  final double innerOpacity;
  final double idle;
  final Color jawf;
  final Color halq;
  final Color lisaan;
  final Color shafatain;
  final Color khayshum;
  final Color spark;
  final Color flow;
  final Color nasalFlow;
  final Color halqText;
  const MakhrajPalette({
    required this.skin,
    required this.line,
    required this.lineOpacity,
    required this.innerOpacity,
    required this.idle,
    required this.jawf,
    required this.halq,
    required this.lisaan,
    required this.shafatain,
    required this.khayshum,
    required this.spark,
    required this.flow,
    required this.nasalFlow,
    required this.halqText,
  });

  Color of(MakhrajArea area) => switch (area) {
        MakhrajArea.jawf => jawf,
        MakhrajArea.halqDeep || MakhrajArea.halqMiddle || MakhrajArea.halqNear => halq,
        MakhrajArea.lisaan => lisaan,
        MakhrajArea.shafatain => shafatain,
        MakhrajArea.khayshum => khayshum,
      };

  static const dark = MakhrajPalette(
    skin: Color(0x0FFBF7EE),
    line: Color(0xFFDCD5C6),
    lineOpacity: 0.7,
    innerOpacity: 0.35,
    idle: 0.16,
    jawf: Color(0xFFEFA556),
    halq: Color(0xFFDD6FA2),
    lisaan: Color(0xFF75A3E8),
    shafatain: Color(0xFFEF7166),
    khayshum: Color(0xFF3FC7B2),
    spark: Color(0xFFFFF3D1),
    flow: Color(0xFFF4D797),
    nasalFlow: Color(0xFF8FE6D7),
    halqText: Color(0xFFF6C7DC),
  );

  static const light = MakhrajPalette(
    skin: Color(0xFFF6E7D8),
    line: Color(0xFF8C6A55),
    lineOpacity: 0.9,
    innerOpacity: 0.45,
    idle: 0.14,
    jawf: Color(0xFFE08E3C),
    halq: Color(0xFFB3477A),
    lisaan: Color(0xFF3A6FB8),
    shafatain: Color(0xFFC8413F),
    khayshum: Color(0xFF1F8A7E),
    spark: Color(0xFFFFFBF0),
    flow: Color(0xFFC9852F),
    nasalFlow: Color(0xFF1F8A7E),
    halqText: Color(0xFF8E2F5C),
  );
}

// ── geometry ────────────────────────────────────────────────────────────────

/// Absolute M / C / L / Z path data, the subset the diagram is written in.
Path _svg(String d) {
  final path = Path();
  final tokens = RegExp(r'[MCLZ]|-?\d+(?:\.\d+)?').allMatches(d).map((m) => m.group(0)!).toList();
  var i = 0;
  double n() => double.parse(tokens[i++]);
  String command = 'M';
  while (i < tokens.length) {
    final token = tokens[i];
    if (token.length == 1 && 'MCLZ'.contains(token)) {
      command = token;
      i++;
      if (command == 'Z') {
        path.close();
        continue;
      }
    }
    switch (command) {
      case 'M':
        path.moveTo(n(), n());
        command = 'L';
      case 'L':
        path.lineTo(n(), n());
      case 'C':
        path.cubicTo(n(), n(), n(), n(), n(), n());
    }
  }
  return path;
}

const String _dHead = 'M190 382 C190 350 196 322 212 300 C232 272 240 234 232 196 C222 146 180 116 132 118 '
    'C94 120 70 144 64 176 C62 188 58 196 50 206 C44 214 42 222 48 226 C54 229 60 230 60 236 '
    'C60 240 56 243 57 247 C58 252 64 252 63 257 C62 262 57 264 60 270 C64 278 76 280 84 286 '
    'C96 294 118 296 128 304 C134 312 134 340 132 382';
const String _dPalate = 'M66 238 C84 232 110 230 132 234 C146 237 154 244 158 254';
const String _dNasal = 'M60 222 C80 208 112 202 142 208 C156 211 164 222 162 236';
const String _dTongue = 'M70 262 C80 250 104 244 128 248 C146 251 154 262 152 282 C151 296 150 306 152 318';
const String _dThroat = 'M166 240 C170 262 170 300 168 330 C167 350 166 366 164 382';
const String _dSound = 'M160 360 C160 334 160 312 160 292 C160 272 154 258 140 250 C124 242 100 242 80 250 '
    'C70 254 62 256 50 257 L20 257';
const String _dNasalRoute = 'M160 360 C160 330 160 300 160 270 C160 250 158 238 148 226 C130 214 100 214 76 220 '
    'C66 222 56 224 44 224 L24 222';

class _Dot {
  final Offset at;
  final double radius;
  final double opacity;
  const _Dot(this.at, this.radius, this.opacity);
}

class _Ring {
  final Offset at;
  final double radius;
  final double opacity;
  final Color? colour;
  const _Ring(this.at, this.radius, this.opacity, [this.colour]);
}

class _Flow {
  final ui.PathMetric route;
  final int count;
  final double speed;
  final double amount;
  final Color colour;
  const _Flow(this.route, this.count, this.speed, this.amount, this.colour);
}

class _Text {
  final String text;
  final Offset at;
  final double size;
  final double opacity;
  final Color colour;
  final bool arabic;
  const _Text(this.text, this.at, this.size, this.opacity, this.colour, {this.arabic = true});
}

/// Everything that changes from frame to frame.
class _Frame {
  final Map<MakhrajArea, double> lit = {};
  final Map<MakhrajArea, double> glow = {};
  double lipClose = 0;
  bool lowerLipOnly = false;
  double tongueDy = 0;
  final List<_Dot> dots = [];
  final List<_Ring> rings = [];
  final List<_Flow> flows = [];
  final List<_Text> texts = [];
  (Offset, Offset, Color)? leader;
}

double _seg(double t, double start, double dur) => ((t - start) / dur).clamp(0.0, 1.0);
double _eOut(double x) => Curves.easeOutCubic.transform(x.clamp(0.0, 1.0));
double _eIO(double x) => Curves.easeInOutCubic.transform(x.clamp(0.0, 1.0));
double _frac(double x) => x - x.floorToDouble();

class MakhrajHeadPainter extends CustomPainter {
  final MakhrajScene scene;
  final List<Makhraj> makhraj;
  final ValueListenable<double> time;
  final MakhrajPalette palette;
  final bool still;

  MakhrajHeadPainter({
    required this.scene,
    required this.makhraj,
    required this.time,
    required this.palette,
    required this.still,
  }) : super(repaint: time);

  /// The design box the geometry is drawn in.
  static const Rect box = Rect.fromLTWH(14, 110, 236, 266);

  /// The mouth and upper throat, at [box]'s proportions: a letter made there
  /// is shown closer, where its point is not lost in the whole head.
  static const Rect mouth = Rect.fromLTWH(26, 150, 168, 189.4);

  Rect get _view {
    if (scene != MakhrajScene.letter || makhraj.isEmpty) return box;
    final deep = makhraj.any((m) => m.area == MakhrajArea.halqDeep || m.area == MakhrajArea.jawf);
    return deep ? box : mouth;
  }

  static final Path _head = _svg(_dHead);
  static final Path _skin = _svg('$_dHead Z');
  static final Path _palate = _svg(_dPalate);
  static final Path _nasal = _svg(_dNasal);
  static final Path _tongue = _svg(_dTongue);
  static final Path _throat = _svg(_dThroat);
  static final Path _khayshum = _svg('$_dNasal L158 254 C154 244 146 237 132 234 C110 230 84 232 66 238 Z');
  static final Path _jawf = _svg('$_dPalate L152 282 C154 262 146 251 128 248 C104 244 80 250 70 262 Z');
  static final Path _lisaan = _svg('$_dTongue L140 312 C118 300 92 290 74 276 Z');
  static final Path _halq = _svg('$_dThroat L150 382 L152 318 C150 306 151 296 152 282 L158 254 Z');
  static final ui.PathMetric _soundRoute = _svg(_dSound).computeMetrics().first;
  static final ui.PathMetric _nasalRoute = _svg(_dNasalRoute).computeMetrics().first;
  static const Map<MakhrajArea, Rect> _halqBands = {
    MakhrajArea.halqNear: Rect.fromLTRB(130, 228, 190, 292),
    MakhrajArea.halqMiddle: Rect.fromLTRB(130, 292, 190, 336),
    MakhrajArea.halqDeep: Rect.fromLTRB(130, 336, 190, 392),
  };

  /// The throat cut into its three bands as paths of their own, so a band's
  /// glow can spread past its edge instead of being cut square by a clip.
  static final Map<MakhrajArea, Path> _halqBandPaths = {
    for (final band in _halqBands.entries)
      band.key: Path.combine(PathOperation.intersect, _halq, Path()..addRect(band.value)),
  };
  static const Offset _upperLip = Offset(62, 247);
  static const Offset _lowerLip = Offset(62.5, 262);
  static const double _upperLipClosed = 249.6;
  static const double _lowerLipClosed = 258.6;
  static const Offset _letterSlot = Offset(38, 150);
  static const Offset _noonPoint = Offset(83, 247);
  static const Offset _lipsPoint = Offset(59, 254.5);

  /// Qalqalah's five letters and where each bounces.
  static const List<(String, Offset, bool)> _qalqalah = [
    ('ق', Offset(143, 246), true),
    ('ط', Offset(77, 248), true),
    ('ب', Offset(59, 254.5), false),
    ('ج', Offset(108, 242), true),
    ('د', Offset(80, 249), true),
  ];

  static const List<MakhrajArea> _areaCycle = [
    MakhrajArea.shafatain,
    MakhrajArea.lisaan,
    MakhrajArea.jawf,
    MakhrajArea.khayshum,
    MakhrajArea.halqNear,
    MakhrajArea.halqMiddle,
    MakhrajArea.halqDeep,
  ];
  static const double _areaStart = 0.6;
  static const double _areaPeriod = 1.1;
  static const double _qalqalahPeriod = 1.2;
  static const double _letterPeriod = 2.0;
  static const double _letterHold = 4.0;
  static const double _countLead = 0.4;

  /// The area [MakhrajScene.areas] is lighting at [t], for the legend.
  static MakhrajArea? currentArea(double t) {
    if (t < _areaStart) return null;
    return _areaCycle[((t - _areaStart) / _areaPeriod).floor() % _areaCycle.length];
  }

  static double _countDuration(MakhrajScene scene) => scene == MakhrajScene.ghunnah ? 0.8 : 0.55;
  static double _countCycle(MakhrajScene scene, int counts) => _countLead + counts * _countDuration(scene) + 1.1;

  /// How far beat [i] of [counts] has filled at [t], 0..1, for the count row.
  static double countFill(MakhrajScene scene, int counts, double t, int i) {
    final dur = _countDuration(scene);
    final f = t % _countCycle(scene, counts);
    return _seg(f, _countLead + i * dur, dur);
  }

  // Paints are made once; only colours change per frame.
  final Paint _fill = Paint();
  final Paint _glow = Paint();
  final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final Map<String, TextPainter> _textCache = {};

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final f = _frame(t);
    final view = _view;
    final k = math.min(size.width / view.width, size.height / view.height);
    canvas.save();
    canvas.translate((size.width - view.width * k) / 2, (size.height - view.height * k) / 2);
    canvas.scale(k);
    canvas.translate(-view.left, -view.top);
    // A close-up is a crop of the head: rounded, like a tile, rather than cut square.
    canvas.clipRRect(RRect.fromRectAndRadius(view, Radius.circular(view == box ? 0 : 10)));

    _fill.color = palette.skin;
    canvas.drawPath(_skin, _fill);

    _region(canvas, _khayshum, MakhrajArea.khayshum, f);
    _region(canvas, _jawf, MakhrajArea.jawf, f);
    for (final band in _halqBandPaths.entries) {
      _region(canvas, band.value, band.key, f);
    }
    canvas.save();
    canvas.translate(0, f.tongueDy);
    _region(canvas, _lisaan, MakhrajArea.lisaan, f);
    _line(canvas, _tongue, palette.innerOpacity + 0.15, 1.2);
    canvas.restore();
    _lips(canvas, f);

    _line(canvas, _head, palette.lineOpacity, 1.4);
    for (final p in [_palate, _nasal, _throat]) {
      _line(canvas, p, palette.innerOpacity, 1.1);
    }

    for (final flow in f.flows) {
      _drawFlow(canvas, flow, t);
    }
    for (final ring in f.rings) {
      if (ring.opacity <= 0.01) continue;
      _stroke
        ..color = (ring.colour ?? palette.flow).withValues(alpha: ring.opacity.clamp(0.0, 1.0))
        ..strokeWidth = 1.2
        ..maskFilter = null;
      canvas.drawCircle(ring.at, ring.radius, _stroke);
    }
    for (final dot in f.dots) {
      if (dot.opacity <= 0.01) continue;
      _glow
        ..color = palette.flow.withValues(alpha: (0.85 * dot.opacity).clamp(0.0, 1.0))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(dot.at, dot.radius * 2.3, _glow);
      _fill.color = palette.spark.withValues(alpha: dot.opacity.clamp(0.0, 1.0));
      canvas.drawCircle(dot.at, dot.radius, _fill);
    }
    final leader = f.leader;
    if (leader != null) {
      _stroke
        ..color = leader.$3.withValues(alpha: 0.7)
        ..strokeWidth = 0.8
        ..maskFilter = null;
      canvas.drawLine(leader.$1, leader.$2, _stroke);
    }
    for (final text in f.texts) {
      if (text.opacity > 0.02) _paintText(canvas, text);
    }
    canvas.restore();
  }

  void _region(Canvas canvas, Path path, MakhrajArea area, _Frame f) {
    final colour = palette.of(area);
    final a = (f.lit[area] ?? 0).clamp(0.0, 1.0);
    final g = (f.glow[area] ?? 0).clamp(0.0, 1.0);
    if (g > 0.01) {
      _glow
        ..color = colour.withValues(alpha: 0.9 * g)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawPath(path, _glow);
    }
    _fill.color = colour.withValues(alpha: palette.idle + (0.9 - palette.idle) * a);
    canvas.drawPath(path, _fill);
  }

  void _lips(Canvas canvas, _Frame f) {
    final colour = palette.shafatain;
    final a = (f.lit[MakhrajArea.shafatain] ?? 0).clamp(0.0, 1.0);
    final g = (f.glow[MakhrajArea.shafatain] ?? 0).clamp(0.0, 1.0);
    final base = palette.idle * 2;
    final c = f.lipClose.clamp(0.0, 1.0);
    final upper = Offset(_upperLip.dx, _upperLip.dy + (_upperLipClosed - _upperLip.dy) * c);
    final lower = Offset(_lowerLip.dx, _lowerLip.dy + (_lowerLipClosed - _lowerLip.dy) * c);
    for (final (centre, isLower) in [(upper, false), (lower, true)]) {
      final on = !f.lowerLipOnly || isLower;
      final rect = Rect.fromCenter(center: centre, width: 10.4, height: 8.8);
      if (on && g > 0.01) {
        _glow
          ..color = colour.withValues(alpha: 0.9 * g)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
        canvas.drawOval(rect, _glow);
      }
      _fill.color = colour.withValues(alpha: base + (0.95 - base) * (on ? a : 0));
      canvas.drawOval(rect, _fill);
    }
  }

  void _line(Canvas canvas, Path path, double opacity, double width) {
    _stroke
      ..color = palette.line.withValues(alpha: opacity)
      ..strokeWidth = width
      ..maskFilter = null;
    canvas.drawPath(path, _stroke);
  }

  void _drawFlow(Canvas canvas, _Flow flow, double t) {
    if (flow.amount <= 0.01) return;
    // The route as a dotted line, so the path the air takes stays readable
    // between particles.
    _stroke
      ..color = flow.colour.withValues(alpha: 0.25 * flow.amount)
      ..strokeWidth = 1.5
      ..maskFilter = null;
    final length = flow.route.length;
    for (var d = 0.0; d < length; d += 5.5) {
      canvas.drawPath(flow.route.extractPath(d, math.min(d + 1.5, length)), _stroke);
    }
    for (var i = 0; i < flow.count; i++) {
      final phase = _frac(t * flow.speed + i / flow.count);
      final at = flow.route.getTangentForOffset(length * phase)?.position;
      if (at == null) continue;
      final a = flow.amount * (phase < 0.08 ? phase / 0.08 : phase > 0.86 ? (1 - phase) / 0.14 : 1);
      _glow
        ..color = flow.colour.withValues(alpha: 0.8 * a)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      canvas.drawCircle(at, 4.2, _glow);
      _fill.color = palette.spark.withValues(alpha: a);
      canvas.drawCircle(at, 1.9, _fill);
    }
  }

  void _paintText(Canvas canvas, _Text text) {
    final level = (text.opacity * 10).round().clamp(1, 10);
    final key = '${text.text}|${text.size}|${text.colour.toARGB32()}|$level|${text.arabic}';
    final painter = _textCache[key] ??= TextPainter(
      text: TextSpan(
        text: text.text,
        style: text.arabic
            ? AppTypography.arabicWord(fontSize: text.size, color: text.colour.withValues(alpha: level / 10), weight: FontWeight.w700)
            : TextStyle(
                fontFamily: AppTypography.ui,
                fontSize: text.size,
                fontWeight: FontWeight.w600,
                color: text.colour.withValues(alpha: level / 10),
              ),
      ),
      textDirection: text.arabic ? TextDirection.rtl : TextDirection.ltr,
    )..layout();
    // Positions are the text's left edge at its baseline.
    final top = text.at.dy - painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    painter.paint(canvas, Offset(text.at.dx, top));
  }

  // ── scenes ────────────────────────────────────────────────────────────────

  _Frame _frame(double t) {
    final f = _Frame();
    switch (scene) {
      case MakhrajScene.areas:
        _areas(f, t);
      case MakhrajScene.letter:
        _letter(f, t);
      case MakhrajScene.qalqalah:
        _qalqalahScene(f, t);
      case MakhrajScene.madd:
        _madd(f, t);
      case MakhrajScene.ghunnah:
        _ghunnah(f, t);
      case MakhrajScene.ikhfa:
        _ikhfa(f, t);
      case MakhrajScene.idgham:
        _idgham(f, t);
      case MakhrajScene.iqlab:
        _iqlab(f, t);
      case MakhrajScene.izhar:
        _izhar(f, t);
    }
    return f;
  }

  void _set(_Frame f, MakhrajArea area, double lit, [double glow = 0]) {
    f.lit[area] = lit;
    f.glow[area] = glow;
  }

  void _areas(_Frame f, double t) {
    const bandLetters = [('غ خ', 266.0), ('ع ح', 316.0), ('ء ه', 362.0)];
    if (still) {
      for (final area in _areaCycle) {
        _set(f, area, 0.75);
      }
      for (final (letters, y) in bandLetters) {
        f.texts.add(_Text(letters, Offset(175, y), 13, 0.8, palette.halqText));
      }
      return;
    }
    final current = currentArea(t);
    final cf = t >= _areaStart ? _frac((t - _areaStart) / _areaPeriod) : 0.0;
    for (var i = 0; i < _areaCycle.length; i++) {
      final area = _areaCycle[i];
      final base = 0.5 * _eOut(_seg(t, 0.15 + math.min(i, 4) * 0.07, 0.35));
      final on = area == current ? 1 - 0.5 * cf : 0.0;
      _set(f, area, base + 0.5 * on, on);
    }
    for (var b = 0; b < bandLetters.length; b++) {
      final band = _areaCycle[4 + b];
      final opacity = band == current ? 1 - 0.3 * cf : 0.3 * _eOut(_seg(t, 0.45, 0.3));
      f.texts.add(_Text(bandLetters[b].$1, Offset(175, bandLetters[b].$2), 13, opacity, palette.halqText));
    }
  }

  void _letter(_Frame f, double t) {
    if (makhraj.isEmpty) return _areas(f, t);
    final index = (t / _letterHold).floor() % makhraj.length;
    final m = makhraj[index];
    final local = t % _letterHold;
    final on = _eOut(_seg(local, 0.05, 0.4));
    final phase = _frac(local / _letterPeriod);
    final pulse = math.exp(-phase * 3);
    final ring = _seg(phase, 0, 0.7);

    switch (m.id) {
      case 'jawf':
        _set(f, MakhrajArea.jawf, on * (0.7 + 0.2 * pulse), on * (0.45 + 0.3 * pulse));
        for (final band in _halqBands.keys) {
          _set(f, band, 0.3 * on);
        }
        f.flows.add(_Flow(_soundRoute, 10, 0.35, on, palette.flow));
        return;
      case 'ash_shafatain':
        // The lips close and open, as for ب م; the air leaves as a ring.
        final c = phase < 0.3 ? _eIO(phase / 0.3) : phase < 0.55 ? 1.0 : phase < 0.72 ? 1 - _eIO((phase - 0.55) / 0.17) : 0.0;
        f.lipClose = c;
        _set(f, MakhrajArea.shafatain, on * (0.55 + 0.45 * c), on * (0.45 + 0.55 * c));
        final rf = _frac(phase - 0.55);
        if (rf < 0.6) f.rings.add(_Ring(const Offset(56, 254.5), 3 + 12 * _eOut(rf / 0.6), 0.8 * (1 - rf / 0.6) * on, palette.shafatain));
        return;
      case 'batn_ush_shafah':
        f.lowerLipOnly = true;
        _set(f, MakhrajArea.shafatain, on * (0.6 + 0.4 * pulse), on * (0.4 + 0.6 * pulse));
      default:
        _set(f, m.area, on * (0.6 + 0.4 * pulse), on * (0.35 + 0.65 * pulse));
    }
    final point = m.point;
    if (point != null) {
      f.dots.add(_Dot(point, 2.4 + 1.2 * pulse, on));
      if (ring < 1) f.rings.add(_Ring(point, 3 + 14 * _eOut(ring), 0.8 * (1 - ring) * on));
    }
    if (_isHalq(m.area)) {
      final y = switch (m.area) { MakhrajArea.halqNear => 266.0, MakhrajArea.halqMiddle => 316.0, _ => 362.0 };
      f.texts.add(_Text(m.letters, Offset(171, y), 12, on, palette.halqText));
    }
  }

  void _qalqalahScene(_Frame f, double t) {
    final i = (t / _qalqalahPeriod).floor() % _qalqalah.length;
    final phase = _frac(t / _qalqalahPeriod);
    final (letter, at, tongue) = _qalqalah[i];
    final hit = math.exp(-phase * 4);
    final bounce = (math.sin(phase * math.pi * 2.2)).abs() * math.exp(-phase * 3.5);
    _set(f, MakhrajArea.lisaan, tongue ? 0.35 + 0.65 * hit : 0.15, tongue ? hit : 0);
    _set(f, MakhrajArea.shafatain, tongue ? 0.15 : 0.35 + 0.65 * hit, tongue ? 0 : hit);
    f.lipClose = tongue ? 0 : math.max(0, 1 - phase * 3);
    final dy = tongue ? -2.6 * bounce : 0.0;
    f.tongueDy = dy;
    f.dots.add(_Dot(Offset(at.dx, at.dy + dy), 2.6 + 1.6 * hit, 0.4 + 0.6 * hit));
    f.rings.add(_Ring(at, 3 + 16 * _eOut(phase), 0.9 * (1 - phase)));
    final fade = math.min(1.0, phase * 6) * (phase > 0.86 ? (1 - phase) / 0.14 : 1);
    f.texts.add(_Text(letter, Offset(_letterSlot.dx, _letterSlot.dy - 6 * bounce), 30, fade, palette.line));
    for (var j = 0; j < _qalqalah.length; j++) {
      f.texts.add(_Text(_qalqalah[j].$1, Offset(18 + (_qalqalah.length - 1 - j) * 9.0, 172), 10, j == i ? 0.95 : 0.4, j == i ? palette.lisaan : palette.line));
    }
  }

  void _madd(_Frame f, double t) {
    final on = still ? 1.0 : _eOut(_seg(t, 0.1, 0.4));
    _set(f, MakhrajArea.jawf, 0.85 * on, (0.55 + 0.25 * math.sin(t * 2.5)) * on);
    for (final band in _halqBands.keys) {
      _set(f, band, 0.6 * on, 0.3 * on);
    }
    f.flows.add(_Flow(_soundRoute, 10, 0.35, on, palette.flow));
  }

  void _ghunnah(_Frame f, double t) {
    final on = still ? 1.0 : _eOut(_seg(t, 0.1, 0.5));
    final dur = _countDuration(MakhrajScene.ghunnah);
    final local = t >= _countLead ? (t - _countLead) % _countCycle(MakhrajScene.ghunnah, 2) : -1.0;
    final beat = local >= 0 && local < 2 * dur ? math.exp(-((local % dur) / dur) * 2.6) : 0.0;
    _set(f, MakhrajArea.khayshum, on * (0.6 + 0.4 * beat), on * (0.55 + 0.45 * beat));
    for (final band in _halqBands.keys) {
      _set(f, band, 0.35 * on, 0.15 * on);
    }
    _set(f, MakhrajArea.lisaan, 0.2 * on);
    f.flows.add(_Flow(_nasalRoute, 14, 0.3, on, palette.nasalFlow));
    _nasalLabel(f, on);
  }

  void _nasalLabel(_Frame f, double opacity) {
    f.texts.add(_Text('الخيشوم', const Offset(68, 178), 12, opacity, palette.khayshum));
    f.texts.add(_Text('Khayshum', const Offset(68, 190), 7.5, 0.85 * opacity, palette.khayshum, arabic: false));
    f.leader = (const Offset(100, 194), const Offset(106, 209), palette.khayshum);
  }

  void _ikhfa(_Frame f, double t) {
    final on = still ? 1.0 : _eOut(_seg(t, 0.1, 0.5));
    final beat = 0.5 + 0.5 * math.sin(t * 2.4);
    // The tongue rises towards the noon's place but stops short of it.
    f.tongueDy = -1.6 * on;
    _set(f, MakhrajArea.lisaan, 0.4 * on, 0.15 * on);
    _set(f, MakhrajArea.khayshum, on * (0.55 + 0.35 * beat), on * (0.4 + 0.4 * beat));
    f.flows.add(_Flow(_nasalRoute, 10, 0.3, on, palette.nasalFlow));
    f.dots.add(_Dot(Offset(_noonPoint.dx, _noonPoint.dy - 1.6 * on), 2.2, 0.35 * on));
    f.texts.add(_Text('ن', _letterSlot, 30, (0.3 + 0.15 * beat) * on, palette.line));
    _nasalLabel(f, 0.8 * on);
  }

  void _idgham(_Frame f, double t) {
    const period = 2.8;
    final p = _frac(t / period);
    final move = _eIO(_seg(p, 0.25, 0.2));
    final close = _eIO(_seg(p, 0.42, 0.08)) * (1 - _eIO(_seg(p, 0.86, 0.1)));
    final at = Offset.lerp(_noonPoint, _lipsPoint, move)!;
    _set(f, MakhrajArea.lisaan, 0.7 * (1 - move) + 0.15, (1 - move) * 0.6);
    f.lipClose = close;
    _set(f, MakhrajArea.shafatain, 0.3 + 0.7 * close, close);
    _set(f, MakhrajArea.khayshum, 0.1 + 0.7 * close, 0.75 * close);
    final dotFade = 1 - _seg(p, 0.5, 0.15);
    f.dots.add(_Dot(at, 2.6 + 1.4 * close, dotFade));
    final noon = 1 - _eIO(_seg(p, 0.25, 0.2));
    final meem = _eIO(_seg(p, 0.4, 0.15)) * (1 - _seg(p, 0.9, 0.1));
    f.texts.add(_Text('ن', _letterSlot, 30, noon, palette.line));
    f.texts.add(_Text('مّ', _letterSlot, 30, meem, palette.shafatain));
  }

  void _iqlab(_Frame f, double t) {
    const period = 2.4;
    final p = _frac(t / period);
    final c = p < 0.28 ? 0.0 : p < 0.42 ? _eIO((p - 0.28) / 0.14) : p < 0.82 ? 1.0 : p < 0.94 ? 1 - _eIO((p - 0.82) / 0.12) : 0.0;
    f.lipClose = c;
    _set(f, MakhrajArea.shafatain, 0.3 + 0.7 * c, c);
    _set(f, MakhrajArea.khayshum, 0.1 + 0.7 * c, 0.75 * c);
    f.texts.add(_Text('ن', _letterSlot, 30, 1 - c, palette.line));
    f.texts.add(_Text('م', _letterSlot, 30, c, palette.shafatain));
  }

  void _izhar(_Frame f, double t) {
    const period = 2.6;
    final p = _frac(t / period);
    final noon = 1 - _eIO(_seg(p, 0.42, 0.1));
    final throat = _eIO(_seg(p, 0.45, 0.1)) * (1 - _seg(p, 0.9, 0.1));
    _set(f, MakhrajArea.lisaan, 0.25 + 0.6 * noon, 0.7 * noon);
    _set(f, MakhrajArea.halqMiddle, 0.2 + 0.7 * throat, 0.8 * throat);
    final ring = _seg(p, 0, 0.35);
    f.dots.add(_Dot(_noonPoint, 2.6, noon));
    if (ring < 1) f.rings.add(_Ring(_noonPoint, 3 + 12 * _eOut(ring), 0.8 * (1 - ring)));
    f.dots.add(_Dot(const Offset(160, 318), 2.6, throat));
    f.texts.add(_Text('ن', _letterSlot, 30, noon, palette.line));
    f.texts.add(_Text('ع', _letterSlot, 30, throat, palette.halq));
    f.texts.add(_Text('ع ح', const Offset(175, 316), 13, throat, palette.halqText));
  }

  @override
  bool shouldRepaint(MakhrajHeadPainter old) =>
      old.scene != scene || !listEquals(old.makhraj, makhraj) || old.palette != palette || old.still != still || old.time != time;
}
