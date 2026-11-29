import 'dart:ui';

import 'package:flutter/physics.dart';

/// Coasting of a dragged surface: a friction simulation along the direction of the release velocity.
class PanInertia {
  PanInertia(Offset velocity, {this.drag = defaultDrag, this.minSpeed = defaultMinSpeed})
      : speed = velocity.distance,
        direction = velocity.distance == 0 ? Offset.zero : velocity / velocity.distance;

  /// Share of the speed kept after one second (lower stops sooner).
  static const double defaultDrag = 0.1;

  /// Release speed (px/s) below which the surface does not coast.
  static const double defaultMinSpeed = 120;

  /// Speed (px/s) at which the coasting is considered finished.
  static const double stopSpeed = 12;

  final double drag;
  final double minSpeed;
  final double speed;
  final Offset direction;

  bool get active => speed >= minSpeed;

  /// One-dimensional simulation of the travelled distance (px) over time (s).
  Simulation get simulation => FrictionSimulation(
        drag,
        0,
        speed,
        tolerance: const Tolerance(velocity: stopSpeed, distance: 0.5),
      );

  /// Screen offset covered after the travelled [distance].
  Offset offsetFor(double distance) => direction * distance;

  /// Total distance the surface travels before it stops.
  double get totalDistance => (simulation as FrictionSimulation).finalX;
}
