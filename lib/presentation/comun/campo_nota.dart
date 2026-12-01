import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../domain/calificacion/esquema.dart';

/// Campo para una nota: número dentro de la escala o letra, según el esquema.
/// `valor` es el valor guardado (num, String o null) y `alCambiar` recibe el nuevo
/// valor válido (o null si se vació).
class CampoNota extends StatefulWidget {
  const CampoNota({
    super.key,
    required this.esquema,
    required this.etiqueta,
    required this.valor,
    required this.alCambiar,
    this.ayuda,
  });

  final Esquema esquema;
  final String etiqueta;
  final Object? valor;
  final ValueChanged<Object?> alCambiar;
  final String? ayuda;

  @override
  State<CampoNota> createState() => _CampoNotaState();
}

class _CampoNotaState extends State<CampoNota> {
  late final TextEditingController _c;
  String? _error;

  @override
  void initState() {
    super.initState();
    final v = widget.valor;
    _c = TextEditingController(text: v is num ? _texto(v) : '');
  }

  static String _texto(num v) => v == v.roundToDouble() ? pyG(v) : v.toString();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _cambio(String s) {
    final esq = widget.esquema;
    final t = s.trim().replaceAll(',', '.');
    if (t.isEmpty) {
      setState(() => _error = null);
      widget.alCambiar(null);
      return;
    }
    final n = double.tryParse(t);
    if (n == null || n < esq.minimo || n > esq.maximo) {
      setState(() => _error = 'Entre ${pyG(esq.minimo)} y ${pyG(esq.maximo)}');
      return;
    }
    setState(() => _error = null);
    widget.alCambiar(n);
  }

  @override
  Widget build(BuildContext context) {
    final esq = widget.esquema;
    if (esq.usaLetras) {
      final v = widget.valor is String ? widget.valor as String : null;
      return DropdownButtonFormField<String?>(
        initialValue: v,
        decoration: InputDecoration(labelText: widget.etiqueta, helperText: widget.ayuda),
        items: [
          const DropdownMenuItem(value: null, child: Text('Pendiente')),
          for (final l in esq.letras!.keys) DropdownMenuItem(value: l, child: Text(l)),
        ],
        onChanged: widget.alCambiar,
      );
    }
    return TextField(
      controller: _c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: widget.etiqueta,
        hintText: widget.ayuda ?? 'pendiente',
        errorText: _error,
      ),
      onChanged: _cambio,
    );
  }
}
