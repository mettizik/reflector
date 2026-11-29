import 'package:flutter/material.dart';

import '../data/emotions.dart';
import '../theme.dart';
import '../widgets/buttons.dart';
import '../widgets/glass.dart';
import '../widgets/quad_picker.dart';
import 'add_emotion_screen.dart';
import 'ocean_view.dart';

/// Two-step emotion choice: a rough position on the pleasantness x energy square,
/// then a word on the map. Returns the chosen emotion or null when cancelled.
/// With [current] the square is skipped and the map opens with that word selected.
Future<Emotion?> pickEmotion(
  BuildContext context, {
  Set<int> pickedIds = const {},
  Emotion? current,
}) {
  final navigator = Navigator.of(context);
  if (current != null) {
    return navigator.push<Emotion>(
      MaterialPageRoute(
        builder: (_) => _OceanScreen(
          v: current.v,
          e: current.e,
          pickedIds: pickedIds,
          current: current,
        ),
      ),
    );
  }
  return navigator.push<Emotion>(
    MaterialPageRoute(builder: (_) => _QuadScreen(pickedIds: pickedIds)),
  );
}

class _QuadScreen extends StatefulWidget {
  const _QuadScreen({required this.pickedIds});

  final Set<int> pickedIds;

  @override
  State<_QuadScreen> createState() => _QuadScreenState();
}

class _QuadScreenState extends State<_QuadScreen> {
  static double _lastV = 0.4;
  static double _lastE = 0.3;

  double _v = _lastV;
  double _e = _lastE;

  String get _state {
    final a = _v > 0.15 ? 'приємно' : (_v < -0.15 ? 'неприємно' : 'десь посередині');
    final b = _e > 0.15 ? 'багато енергії' : (_e < -0.15 ? 'мало енергії' : 'енергії помірно');
    return '$a, $b';
  }

  Future<void> _next() async {
    _lastV = _v;
    _lastE = _e;
    final navigator = Navigator.of(context);
    final picked = await navigator.push<Emotion>(
      MaterialPageRoute(
        builder: (_) => _OceanScreen(v: _v, e: _e, pickedIds: widget.pickedIds),
      ),
    );
    if (picked != null && mounted) navigator.pop(picked);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Backdrop(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -350) _next();
            if (v > 350) Navigator.pop(context);
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Який це стан?', style: serif(28)),
                  const SizedBox(height: 22),
                  QuadPicker(
                    v: _v,
                    e: _e,
                    onChanged: (v, e) => setState(() {
                      _v = v;
                      _e = e;
                    }),
                  ),
                  const SizedBox(height: 18),
                  Text(_state, style: sans(15, color: t.muted)),
                ],
              ),
            ),
            Positioned(
              left: 14,
              top: pad.top + 12,
              child: BackCircle(onTap: () => Navigator.pop(context)),
            ),
            Positioned(right: 20, bottom: pad.bottom + 22, child: Fab(onTap: _next)),
            ],
          ),
        ),
      ),
    );
  }
}

class _OceanScreen extends StatelessWidget {
  const _OceanScreen({required this.v, required this.e, required this.pickedIds, this.current});

  final double v;
  final double e;
  final Set<int> pickedIds;
  final Emotion? current;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: OceanView(
          focus: current == null ? worldPoint(v, e) : Offset(current!.x, current!.y),
          initial: current,
          pickedIds: pickedIds,
          onBack: () => Navigator.pop(context),
          onConfirm: (emotion) => Navigator.pop(context, emotion),
          onAddOwn: () => Navigator.of(context).push<Emotion>(
            MaterialPageRoute(builder: (_) => const AddEmotionScreen()),
          ),
        ),
      ),
    );
  }
}
