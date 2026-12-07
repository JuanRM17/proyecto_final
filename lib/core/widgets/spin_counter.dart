import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Número que, al cambiar de valor, cuenta desde el anterior hasta el nuevo
/// mientras da un giro completo sobre su eje horizontal.
///
/// Usa [TweenAnimationBuilder]: cada cambio de [value] reinicia una animación
/// de 0 a 1 que interpola el número y el ángulo de giro.
class SpinCounter extends StatefulWidget {
  const SpinCounter({
    super.key,
    required this.value,
    required this.format,
    this.style,
    this.duration = const Duration(milliseconds: 700),
  });

  final double value;
  final String Function(double value) format;
  final TextStyle? style;
  final Duration duration;

  @override
  State<SpinCounter> createState() => _SpinCounterState();
}

class _SpinCounterState extends State<SpinCounter> {
  late double _from = widget.value;
  late double _to = widget.value;

  /// Cambia en cada actualización para que el TweenAnimationBuilder empiece
  /// de cero (con la misma clave solo animaría hacia el nuevo "end").
  int _generation = 0;

  @override
  void didUpdateWidget(SpinCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _to) {
      _from = _to;
      _to = widget.value;
      _generation++;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Primer dibujo: sin animación.
    if (_generation == 0) {
      return Text(widget.format(_to), style: widget.style);
    }

    return TweenAnimationBuilder<double>(
      key: ValueKey(_generation),
      tween: Tween(begin: 0, end: 1),
      duration: widget.duration,
      curve: Curves.easeInOutCubic,
      builder: (context, t, _) {
        final current = _from + (_to - _from) * t;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.002) // perspectiva
            ..rotateX(2 * math.pi * t),
          child: Text(widget.format(current), style: widget.style),
        );
      },
    );
  }
}
