import 'package:material_ui/material_ui.dart';

import '../../core/tema.dart';

/// Logo de StudySmart (el mismo del ícono). Se decodifica al tamaño en pantalla.
class LogoStudySmart extends StatelessWidget {
  const LogoStudySmart({super.key, this.tamano = 40});
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final px = (tamano * MediaQuery.devicePixelRatioOf(context)).round();
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(color: azulStudySmart, borderRadius: BorderRadius.circular(tamano * 0.24)),
      child: Image.asset(
        'assets/icono/foreground.png',
        width: tamano,
        height: tamano,
        cacheWidth: px,
        filterQuality: FilterQuality.medium,
        semanticLabel: 'Logo de StudySmart',
      ),
    );
  }
}
