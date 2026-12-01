import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/tema.dart';
import '../../domain/riesgo/recomendador.dart';

/// Semicírculo animado que muestra la probabilidad de perder la materia.
class IndicadorRiesgo extends StatelessWidget {
  const IndicadorRiesgo({super.key, required this.prob, required this.nivel, this.tamano = 200});

  final double prob;
  final NivelRiesgo nivel;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final color = colorRiesgo(nivel, t.brightness);
    return Semantics(
      label: 'Riesgo de perder la materia: ${(prob * 100).round()} por ciento, nivel ${textoNivel(nivel)}',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: prob.clamp(0, 1)),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => SizedBox(
          width: tamano,
          height: tamano * 0.62,
          child: CustomPaint(
            painter: _Arco(v, color, t.colorScheme.surfaceContainerHighest),
            child: Align(
              alignment: const Alignment(0, 0.75),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${(v * 100).round()} %',
                      style: t.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: color)),
                  Text('Riesgo ${textoNivel(nivel).toLowerCase()}',
                      style: t.textTheme.labelLarge?.copyWith(color: t.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Arco extends CustomPainter {
  _Arco(this.valor, this.color, this.fondo);
  final double valor;
  final Color color, fondo;

  @override
  void paint(Canvas canvas, Size size) {
    final grosor = size.width * 0.09;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height - grosor / 2),
      radius: size.width / 2 - grosor / 2,
    );
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = grosor;
    canvas.drawArc(rect, math.pi, math.pi, false, p..color = fondo);
    if (valor > 0) canvas.drawArc(rect, math.pi, math.pi * valor, false, p..color = color);
  }

  @override
  bool shouldRepaint(_Arco old) => old.valor != valor || old.color != color || old.fondo != fondo;
}

/// Etiqueta de color con el nivel de riesgo.
class ChipNivel extends StatelessWidget {
  const ChipNivel(this.nivel, {super.key});
  final NivelRiesgo nivel;

  @override
  Widget build(BuildContext context) {
    final c = colorRiesgo(nivel, Theme.of(context).brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(999)),
      child: Text(textoNivel(nivel),
          style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 13)),
    );
  }
}
