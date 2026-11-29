import 'package:emotion_app/widgets/pan_inertia.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('slow release does not coast', () {
    expect(PanInertia(const Offset(30, 10)).active, isFalse);
    expect(PanInertia(Offset.zero).active, isFalse);
  });

  test('coasting follows the release direction', () {
    final inertia = PanInertia(const Offset(0, -2000));
    expect(inertia.active, isTrue);
    final step = inertia.offsetFor(100);
    expect(step.dx, closeTo(0, 1e-9));
    expect(step.dy, closeTo(-100, 1e-9));
  });

  test('faster release travels further', () {
    final slow = PanInertia(const Offset(600, 0)).totalDistance;
    final fast = PanInertia(const Offset(3000, 0)).totalDistance;
    expect(fast, greaterThan(slow * 4));
  });

  test('simulation ends near the total distance', () {
    final inertia = PanInertia(const Offset(1500, 0));
    final sim = inertia.simulation;
    expect(sim.x(0), 0);
    expect(sim.isDone(20), isTrue);
    expect(sim.x(20), closeTo(inertia.totalDistance, 1));
  });
}
