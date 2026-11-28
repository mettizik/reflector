import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../data/emotions.dart';
import '../data/field_image.dart';
import '../theme.dart';
import '../widgets/buttons.dart';
import '../widgets/emotion_shape.dart';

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
    required this.hint,
    required this.focus,
    required this.onBack,
    required this.onConfirm,
    this.pickedIds = const {},
  });

  final String hint;

  /// Base map point the view is centred on at the start.
  final Offset focus;
  final VoidCallback onBack;
  final void Function(Emotion) onConfirm;

  /// Emotions already chosen (shown dimmed and unavailable).
  final Set<int> pickedIds;

  @override
  State<OceanView> createState() => _OceanViewState();
}

class _OceanViewState extends State<OceanView> {
  static const double _maxScale = 1.6;
  static const double _stretch = 0.75;
  static const double _side = 64;
  static const double _barH = 70;
  static const double _mini = 56;
  static const double _overscroll = 120;

  final TransformationController _view = TransformationController();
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
  ({double s, Offset c})? _saved;
  double _gestureStartScale = 1;

  double get _ww => kWorld * _sx;
  double get _wh => kWorld * _sy;
  double get _aw => _vp.width - _side;
  double get _ah => _vp.height - _barH;
  bool get _far => _s < 0.45;

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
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

  void _zoomCentre(double f) => _zoomAt(Offset(_vp.width / 2, _vp.height / 2), _s * f);

  void _overview() {
    final centre = Offset(_vp.width / 2, _vp.height / 2);
    if (_s > _minScale * 1.5) {
      _saved = (s: _s, c: Offset((centre.dx - _tx) / _s, (centre.dy - _ty) / _s));
      _zoomAt(centre, _minScale);
      return;
    }
    final v = _saved;
    if (v != null) {
      _centerOn(v.c.dx, v.c.dy, v.s);
    } else {
      _zoomAt(centre, 0.9);
    }
  }

  void _select(Emotion e) {
    if (widget.pickedIds.contains(e.id)) return;
    setState(() {
      _selected = e;
      _shown = e;
    });
  }

  void _onScale(ScaleUpdateDetails d) {
    if (d.pointerCount > 1) {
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
                          onScaleStart: (_) => _gestureStartScale = _s,
                          onScaleUpdate: _onScale,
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
                                    children: [
                                      for (var i = 0; i < kEmotions.length; i++)
                                        _Word(
                                          emotion: kEmotions[i],
                                          index: i,
                                          x: kEmotions[i].x * _sx,
                                          y: kEmotions[i].y * _sy,
                                          far: _far,
                                          selected: identical(_selected, kEmotions[i]),
                                          picked: widget.pickedIds.contains(kEmotions[i].id),
                                          onTap: () => _select(kEmotions[i]),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(right: 12, top: _barH + 4, child: _miniMap(t)),
                    Positioned(
                      right: 12,
                      top: _barH + 4 + _mini + 14,
                      child: Column(
                        children: [
                          RoundIconButton(
                            icon: Icons.add_rounded,
                            semanticLabel: 'Наблизити',
                            onTap: () => _zoomCentre(1.3),
                          ),
                          const SizedBox(height: 8),
                          RoundIconButton(
                            icon: Icons.remove_rounded,
                            semanticLabel: 'Віддалити',
                            onTap: () => _zoomCentre(1 / 1.3),
                          ),
                          const SizedBox(height: 8),
                          RoundIconButton(
                            icon: Icons.zoom_out_map_rounded,
                            semanticLabel: 'Показати все',
                            onTap: _overview,
                          ),
                        ],
                      ),
                    ),
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOut,
                      left: 12,
                      right: 12,
                      bottom: _selected != null ? 12 : -380,
                      child: _sheet(t),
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

  Widget _topBar(Tokens t) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [withAlphaF(t.bg, 0.94), withAlphaF(t.bg, 0.94), withAlphaF(t.bg, 0)],
            stops: const [0, 0.7, 1],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
          child: Row(
            children: [
              BackCircle(onTap: widget.onBack),
              const SizedBox(width: 12),
              Expanded(child: Text(widget.hint, style: sans(14, color: t.muted, height: 1.35))),
            ],
          ),
        ),
      );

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
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: t.surf,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: t.shadow, blurRadius: 44, offset: const Offset(0, 12))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              EmotionShape(emotion: s, size: 92),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(s.name, style: serif(28, height: 1.1)),
                    const SizedBox(height: 6),
                    Text(s.def, style: sans(15, color: t.muted, height: 1.45)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GhostButton(
                  label: 'Обрати інше',
                  onTap: () => setState(() => _selected = null),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: 'Так, це воно',
                  onTap: () {
                    final sel = _selected;
                    if (sel != null) widget.onConfirm(sel);
                  },
                ),
              ),
            ],
          ),
        ],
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
    required this.onTap,
  });

  final Emotion emotion;
  final int index;
  final double x;
  final double y;
  final bool far;
  final bool selected;
  final bool picked;
  final VoidCallback onTap;

  @override
  State<_Word> createState() => _WordState();
}

class _WordState extends State<_Word> {
  static const BorderRadius _haloShape = BorderRadius.all(Radius.elliptical(76, 62));

  bool _hover = false;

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
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: -24,
                top: -10,
                width: 152,
                height: 124,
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
                          opacity: _hover ? 1 : 0,
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeInOut,
                          child: DecoratedBox(
                            decoration: BoxDecoration(color: e.color, borderRadius: _haloShape),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: widget.picked ? 0.55 : 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: e.color, shape: BoxShape.circle),
                    child: Center(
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
                  ),
                ),
              ),
              if (widget.selected || widget.picked)
                Positioned(
                  left: -7,
                  top: -7,
                  right: -7,
                  bottom: -7,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.selected ? t.accent : t.muted,
                          width: 3,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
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
    for (final e in kEmotions) {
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
