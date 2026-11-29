import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../data/emotions.dart';
import '../data/field_image.dart';
import '../theme.dart';
import '../widgets/buttons.dart';
import '../widgets/emotion_shape.dart';
import '../widgets/glass.dart';
import '../widgets/inputs.dart';
import '../widgets/pan_inertia.dart';

/// Base map point (before aspect scaling) for the axis values [v], [e].
Offset worldPoint(double v, double e) {
  const span = kWorld - 2 * kMargin;
  return Offset(
    kMargin + (placeV(v) + 1) / 2 * span,
    kMargin + (1 - e) / 2 * span,
  );
}

/// Word map that can be dragged and zoomed. A word is chosen only by a tap.
/// The map takes the aspect ratio of the screen, so fully zoomed out it fills it.
class OceanView extends StatefulWidget {
  const OceanView({
    super.key,
    required this.focus,
    required this.onBack,
    required this.onConfirm,
    this.onAddOwn,
    this.pickedIds = const {},
    this.initial,
  });

  /// Word that is selected and centred when the map opens.
  final Emotion? initial;

  /// Lets the user add an emotion of their own; null hides the button.
  final Future<Emotion?> Function()? onAddOwn;

  /// Base map point the view is centred on at the start.
  final Offset focus;
  final VoidCallback onBack;
  final void Function(Emotion) onConfirm;

  /// Emotions already chosen (shown dimmed and unavailable).
  final Set<int> pickedIds;

  @override
  State<OceanView> createState() => _OceanViewState();
}

class _OceanViewState extends State<OceanView> with TickerProviderStateMixin {
  static const double _maxScale = 1.6;
  static const double _stretch = 0.75;
  static const double _side = 64;
  static const double _barH = 70;
  static const double _mini = 56;
  static const double _overscroll = 120;

  /// Distance from the centre of a selected word to the lower edge of its halo (at scale 1).
  static const double _haloReach = 96;
  static const double _sheetGap = 16;

  static const int _waveTotalMs = 2800;
  static const double _waveSpanMs = 950;

  final TransformationController _view = TransformationController();
  late final AnimationController _wave =
      AnimationController(vsync: this, duration: const Duration(milliseconds: _waveTotalMs));
  late final AnimationController _coast = AnimationController.unbounded(vsync: this)
    ..addListener(_onCoastTick);
  late final AnimationController _focusCtl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..addListener(_onFocusTick);
  double _fs0 = 1, _fs1 = 1, _ftx0 = 0, _ftx1 = 0, _fty0 = 0, _fty1 = 0;
  double _focusScale = 0.9;
  Map<int, double> _delays = {};
  Offset _waveDir = Offset.zero;
  Size _vp = Size.zero;
  double _sx = 1;
  double _sy = 1;
  double _minScale = 0.15;
  double _s = 0.9;
  double _tx = 0;
  double _ty = 0;
  bool _ready = false;
  Emotion? _selected;
  Emotion? _shown;
  double _gestureStartScale = 1;
  bool _pinched = false;
  double _inertiaLast = 0;
  PanInertia? _inertia;

  double get _ww => kWorld * _sx;
  double get _wh => kWorld * _sy;
  double get _aw => _vp.width - _side;
  double get _ah => _vp.height - _barH;
  bool get _far => _s < 0.45;

  @override
  void dispose() {
    _coast.dispose();
    _focusCtl.dispose();
    _wave.dispose();
    _view.dispose();
    super.dispose();
  }

  /// A highlight wave crosses the words in a random direction, starting at the viewport edge.
  void _playWave() {
    if (!mounted || MediaQuery.disableAnimationsOf(context) || _vp.isEmpty) return;
    final th = math.Random().nextDouble() * math.pi * 2;
    final dir = Offset(math.cos(th), math.sin(th));
    final words = allEmotions();
    final proj = <int, double>{};
    final visible = <double>[];
    for (final e in words) {
      final sx = e.x * _sx * _s + _tx;
      final sy = e.y * _sy * _s + _ty;
      final t = sx * dir.dx + sy * dir.dy;
      proj[e.id] = t;
      if (sx > -60 && sx < _vp.width + 60 && sy > -60 && sy < _vp.height + 60) visible.add(t);
    }
    if (visible.isEmpty) return;
    final tmin = visible.reduce(math.min);
    final span = math.max(1.0, visible.reduce(math.max) - tmin);
    setState(() {
      _delays = {
        for (final e in words) e.id: math.min(1400.0, math.max(0.0, (proj[e.id]! - tmin) / span) * _waveSpanMs),
      };
      _waveDir = dir;
    });
    _wave.forward(from: 0);
  }

  /// Own emotion: the user adds a word, the map centres on it and it gets selected.
  /// Row of the map on which a selected word is held, as a share of the viewport height.
  static const double _focusRow = 0.34;

  void _onFocusTick() {
    final k = Curves.easeInOutCubic.transform(_focusCtl.value);
    _s = _fs0 + (_fs1 - _fs0) * k;
    _tx = _ftx0 + (_ftx1 - _ftx0) * k;
    _ty = _fty0 + (_fty1 - _fty0) * k;
    _apply();
  }

  /// Slowly moves the map so that [e] sits at the horizontal centre, with room for its description below.
  void _focusOn(Emotion e) {
    _coast.stop();
    final s1 = math.max(_s, 0.9).clamp(_minScale, _maxScale).toDouble();
    _fs0 = _s;
    _ftx0 = _tx;
    _fty0 = _ty;
    _fs1 = s1;
    _ftx1 = _vp.width / 2 - e.x * _sx * s1;
    _fty1 = _vp.height * _focusRow - e.y * _sy * s1;
    _focusScale = s1;
    _focusCtl.forward(from: 0);
  }

  Future<void> _addOwn() async {
    final add = widget.onAddOwn;
    if (add == null) return;
    final e = await add();
    if (e == null || !mounted) return;
    setState(() {
      _selected = e;
      _shown = e;
    });
    _focusOn(e);
  }

  void _layout(Size vp) {
    _vp = vp;
    final a = _ah / _aw;
    final k = math.pow(math.max(a, 1 / a), _stretch).toDouble();
    _sx = a >= 1 ? 1 : k;
    _sy = a >= 1 ? k : 1;
    _minScale = math.min(_aw / _ww, _ah / _wh);
    if (!_ready) {
      _ready = true;
      _s = 0.9.clamp(_minScale, _maxScale).toDouble();
      _centerOn(widget.focus.dx * _sx, widget.focus.dy * _sy, _s, notify: false);
      final initial = widget.initial;
      if (initial != null) {
        _selected = initial;
        _shown = initial;
        _centerOn(initial.x * _sx, initial.y * _sy, _s, notify: false);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _playWave();
        if (initial != null && mounted) _focusOn(initial);
      });
    }
    _clamp();
    _view.value = _matrix();
  }

  Matrix4 _matrix() => Matrix4.identity()
    ..translateByDouble(_tx, _ty, 0, 1)
    ..scaleByDouble(_s, _s, 1, 1);

  void _clamp() {
    final ww = _ww * _s;
    final wh = _wh * _s;
    _tx = ww <= _aw + 0.5
        ? (_aw - ww) / 2
        : _tx.clamp(_vp.width - ww - _overscroll, _overscroll).toDouble();
    _ty = wh <= _ah + 0.5
        ? _barH + (_ah - wh) / 2
        : _ty.clamp(_vp.height - wh - _overscroll, _overscroll).toDouble();
  }

  void _apply() {
    _clamp();
    _view.value = _matrix();
    setState(() {});
  }

  void _centerOn(double x, double y, double s, {bool notify = true}) {
    _s = s;
    _tx = _vp.width / 2 - x * s;
    _ty = _vp.height / 2 - y * s;
    if (notify) _apply();
  }

  void _zoomAt(Offset p, double target) {
    final ns = target.clamp(_minScale, _maxScale).toDouble();
    _tx = p.dx - (p.dx - _tx) * (ns / _s);
    _ty = p.dy - (p.dy - _ty) * (ns / _s);
    _s = ns;
    _apply();
  }

  void _select(Emotion e) {
    if (widget.pickedIds.contains(e.id)) return;
    setState(() {
      _selected = e;
      _shown = e;
    });
    _focusOn(e);
  }

  void _onScaleStart(ScaleStartDetails d) {
    _coast.stop();
    _focusCtl.stop();
    _gestureStartScale = _s;
    _pinched = false;
  }

  /// Lets the map keep drifting after a drag, in proportion to the release speed.
  void _onScaleEnd(ScaleEndDetails d) {
    if (_pinched || MediaQuery.disableAnimationsOf(context)) return;
    final inertia = PanInertia(d.velocity.pixelsPerSecond);
    if (!inertia.active) return;
    _inertia = inertia;
    _inertiaLast = 0;
    _coast.animateWith(inertia.simulation);
  }

  void _onCoastTick() {
    final inertia = _inertia;
    if (inertia == null) return;
    final step = inertia.offsetFor(_coast.value - _inertiaLast);
    _inertiaLast = _coast.value;
    _tx += step.dx;
    _ty += step.dy;
    _apply();
  }

  void _onScale(ScaleUpdateDetails d) {
    if (d.pointerCount > 1) {
      _pinched = true;
      final ns = (_gestureStartScale * d.scale).clamp(_minScale, _maxScale).toDouble();
      _tx = d.localFocalPoint.dx - (d.localFocalPoint.dx - _tx) * (ns / _s);
      _ty = d.localFocalPoint.dy - (d.localFocalPoint.dy - _ty) * (ns / _s);
      _s = ns;
    }
    _tx += d.focalPointDelta.dx;
    _ty += d.focalPointDelta.dy;
    _apply();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, c) {
              final size = Size(c.maxWidth, c.maxHeight);
              if (size != _vp) _layout(size);
              return ClipRect(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: WorldFieldBackdrop(transform: _view, world: Size(_ww, _wh)),
                    ),
                    Positioned.fill(
                      child: Listener(
                        onPointerSignal: (ev) {
                          if (ev is PointerScrollEvent) {
                            _zoomAt(ev.localPosition, _s * math.exp(-ev.scrollDelta.dy * 0.0015));
                          }
                        },
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            _coast.stop();
                            setState(() => _selected = null);
                          },
                          onScaleStart: _onScaleStart,
                          onScaleUpdate: _onScale,
                          onScaleEnd: _onScaleEnd,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: 0,
                                top: 0,
                                width: _ww,
                                height: _wh,
                                child: Transform(
                                  transform: _matrix(),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: _wordWidgets(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(right: 12, top: _barH + 4, child: _miniMap(t)),
                    if (widget.onAddOwn != null && _selected == null)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 22,
                        child: Center(child: _OwnButton(onTap: _addOwn)),
                      ),
                    Positioned(
                      left: 16,
                      right: 16,
                      top: _vp.height * _focusRow + _haloReach * _focusScale + _sheetGap,
                      child: IgnorePointer(
                        ignoring: _selected == null,
                        child: AnimatedOpacity(
                          opacity: _selected != null ? 1 : 0,
                          duration: const Duration(milliseconds: 300),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _sheet(t),
                              const SizedBox(height: 18),
                              Fab(
                                onTap: () {
                                  final sel = _selected;
                                  if (sel != null) widget.onConfirm(sel);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Positioned(left: 0, right: 0, top: 0, child: _topBar(t)),
      ],
    );
  }

  Widget _topBar(Tokens t) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
        child: Row(
          children: [
            BackCircle(onTap: widget.onBack),
            const Spacer(),
            RoundIconButton(icon: Icons.search_rounded, semanticLabel: 'Пошук', onTap: _search),
          ],
        ),
      );

  /// Finds a word by its text and selects it on the map.
  Future<void> _search() async {
    final e = await showDialog<Emotion>(context: context, builder: (_) => const _SearchDialog());
    if (e == null || !mounted) return;
    setState(() {
      _selected = widget.pickedIds.contains(e.id) ? null : e;
      _shown = e;
    });
    if (_selected != null) _focusOn(e);
  }

  List<Widget> _wordWidgets() {
    final words = allEmotions();
    Widget build(Emotion e, int i) => _Word(
          emotion: e,
          index: i,
          x: e.x * _sx,
          y: e.y * _sy,
          far: _far,
          selected: identical(_selected, e),
          picked: widget.pickedIds.contains(e.id),
          wave: _wave,
          waveMs: _waveTotalMs.toDouble(),
          delay: _delays[e.id],
          waveDir: _waveDir,
          onTap: () => _select(e),
        );
    final out = <Widget>[];
    Widget? selected;
    for (var i = 0; i < words.length; i++) {
      if (identical(_selected, words[i])) {
        selected = build(words[i], i);
      } else {
        out.add(build(words[i], i));
      }
    }
    if (selected != null) out.add(selected);
    return out;
  }

  Widget _miniMap(Tokens t) {
    final wide = _ww >= _wh;
    final w = wide ? _mini : _mini * _ww / _wh;
    final h = wide ? _mini * _wh / _ww : _mini;
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          children: [
            const Positioned.fill(child: FieldBackdrop()),
            Positioned.fill(
              child: CustomPaint(painter: _MiniPainter(_view, _vp, Size(_ww, _wh), t.ink)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheet(Tokens t) {
    final s = _shown;
    if (s == null) return const SizedBox.shrink();
    return SizedBox(
      width: double.infinity,
      child: Glass(
        radius: Dim.rCard,
        blur: 18,
        fill: withAlphaF(t.surf, 0.88),
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.name, textAlign: TextAlign.center, style: serif(26, height: 1.15)),
            const SizedBox(height: 8),
            Text(
              s.def,
              textAlign: TextAlign.center,
              style: sans(15, color: t.muted, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opaque pill that opens the "add own emotion" screen.
class _OwnButton extends StatelessWidget {
  const _OwnButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: Dim.buttonH,
        padding: const EdgeInsets.symmetric(horizontal: 26),
        decoration: BoxDecoration(
          color: t.accent,
          borderRadius: BorderRadius.circular(Dim.buttonH / 2),
          boxShadow: [BoxShadow(color: t.shadow, blurRadius: 18, offset: const Offset(0, 6))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, color: t.onAccent),
            const SizedBox(width: 8),
            Text('Своя емоція', style: sans(Dim.buttonFont, w: 700, color: t.onAccent)),
          ],
        ),
      ),
    );
  }
}

/// Text search over all words; pops with the chosen emotion.
class _SearchDialog extends StatefulWidget {
  const _SearchDialog();

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final query = _q.trim().toLowerCase();
    final found = [
      for (final e in allEmotions())
        if (query.isEmpty || e.name.toLowerCase().contains(query)) e,
    ]..sort((a, b) => a.name.compareTo(b.name));
    return Dialog(
      backgroundColor: t.surf,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dim.rCard)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LineField(
              initial: '',
              hint: 'Знайти слово',
              autofocus: true,
              onChanged: (v) => setState(() => _q = v),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: found.length,
                itemBuilder: (context, i) {
                  final e = found[i];
                  return ListTile(
                    dense: true,
                    leading: EmotionShape(emotion: e, size: 28),
                    title: Text(e.name, style: sans(16, w: 600, color: t.ink)),
                    onTap: () => Navigator.pop(context, e),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Word extends StatefulWidget {
  const _Word({
    required this.emotion,
    required this.index,
    required this.x,
    required this.y,
    required this.far,
    required this.selected,
    required this.picked,
    required this.wave,
    required this.waveMs,
    required this.delay,
    required this.waveDir,
    required this.onTap,
  });

  final Emotion emotion;
  final int index;
  final double x;
  final double y;
  final bool far;
  final bool selected;
  final bool picked;
  final Animation<double> wave;
  final double waveMs;
  final double? delay;
  final Offset waveDir;
  final VoidCallback onTap;

  @override
  State<_Word> createState() => _WordState();
}

class _WordState extends State<_Word> {
  static const BorderRadius _haloShape = BorderRadius.all(Radius.elliptical(76, 62));
  static const double _glowMs = 600;
  static const double _bobMs = 1100;
  static const double _push = 7;
  static const double _lift = 6;

  bool _hover = false;

  /// Highlight of the halo while the wave passes: 0 -> 1 -> 0.
  double _glow(double p) => p <= 0 || p >= 1 ? 0 : math.sin(p * math.pi);

  /// Float on the water: up and forward, a counter swing, then rest.
  double _bob(double p) {
    if (p <= 0 || p >= 1) return 0;
    if (p < 0.3) return p / 0.3;
    if (p < 0.65) return 1 - (p - 0.3) / 0.35 * 1.45;
    return -0.45 + (p - 0.65) / 0.35 * 0.45;
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final e = widget.emotion;
    return Positioned(
      left: widget.x - kDisc / 2,
      top: widget.y - kDisc / 2,
      width: kDisc,
      height: kDisc,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedBuilder(
            animation: widget.wave,
            builder: (context, child) {
              final d = widget.delay;
              var glow = 0.0;
              var offset = Offset.zero;
              if (d != null && widget.wave.isAnimating) {
                final ms = widget.wave.value * widget.waveMs - d;
                glow = _glow(ms / _glowMs);
                final b = _bob(ms / _bobMs);
                offset = Offset(widget.waveDir.dx * _push * b, (widget.waveDir.dy * _push - _lift) * b);
              }
              return Transform.translate(
                offset: offset,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: -24,
                      top: -10,
                      width: 152,
                      height: 124,
                      child: AnimatedScale(
                        scale: widget.selected ? 1.4 : 1,
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOut,
                        child: Transform.rotate(
                          angle: (-24 + (widget.index % 6) * 10) * math.pi / 180,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: withAlphaF(e.color, t.halo),
                                    borderRadius: _haloShape,
                                  ),
                                ),
                              ),
                              Positioned.fill(
                                child: AnimatedOpacity(
                                  opacity: _hover || widget.selected ? 1 : 0,
                                  duration: const Duration(milliseconds: 900),
                                  curve: Curves.easeInOut,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(color: e.color, borderRadius: _haloShape),
                                  ),
                                ),
                              ),
                              if (glow > 0)
                                Positioned.fill(
                                  child: Opacity(
                                    opacity: glow * 0.86,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(color: e.color, borderRadius: _haloShape),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    child!,
                  ],
                ),
              );
            },
            child: Positioned.fill(
              child: Opacity(
                opacity: widget.picked ? 0.45 : 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: e.color, shape: BoxShape.circle),
                  child: Stack(
                    children: [
                      if (e.id > 1000)
                        Positioned.fill(
                          child: CustomPaint(painter: _DashedRing(withAlphaF(t.ink, 0.35))),
                        ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: AnimatedOpacity(
                            opacity: widget.far ? 0 : 1,
                            duration: const Duration(milliseconds: 200),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (final line in e.name.split(' '))
                                    Text(
                                      line,
                                      softWrap: false,
                                      textScaler: TextScaler.noScaling,
                                      style: sans(14, w: 700, color: e.textColor),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Thin dashed ring that marks a word added by the user.
class _DashedRing extends CustomPainter {
  _DashedRing(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2 - 5;
    final c = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const dashes = 36;
    for (var i = 0; i < dashes; i += 2) {
      final a0 = 2 * math.pi * i / dashes;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), a0, 2 * math.pi / dashes, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedRing old) => old.color != color;
}

class _MiniPainter extends CustomPainter {
  _MiniPainter(this.ctrl, this.vp, this.world, this.ink) : super(repaint: ctrl);

  final TransformationController ctrl;
  final Size vp;
  final Size world;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final kx = size.width / world.width;
    final ky = size.height / world.height;
    final sx = world.width / kWorld;
    final sy = world.height / kWorld;
    for (final e in allEmotions()) {
      canvas.drawCircle(Offset(e.x * sx * kx, e.y * sy * ky), 2.2, Paint()..color = e.color);
    }
    final m = ctrl.value;
    final s = m.storage[0];
    if (s <= 0 || vp.isEmpty) return;
    final rect = Rect.fromLTWH(
      math.max(0.0, -m.storage[12] / s * kx),
      math.max(0.0, -m.storage[13] / s * ky),
      math.min(size.width, vp.width / s * kx),
      math.min(size.height, vp.height / s * ky),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = ink,
    );
  }

  @override
  bool shouldRepaint(_MiniPainter old) => old.vp != vp || old.ink != ink || old.world != world;
}
