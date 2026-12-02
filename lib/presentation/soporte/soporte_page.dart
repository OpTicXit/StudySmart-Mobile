import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../comun/logo.dart';
import '../providers.dart';

/// Número de soporte por WhatsApp (formato de wa.me).
const numeroSoporte = '573024432590';
const numeroSoporteVisible = '+57 302 443 2590';

enum MotivoSoporte { problema, sugerencia, escala, otro }

const textosMotivo = {
  MotivoSoporte.problema: 'Tengo un problema',
  MotivoSoporte.sugerencia: 'Tengo una sugerencia',
  MotivoSoporte.escala: 'Mi escala no aparece',
  MotivoSoporte.otro: 'Otra consulta',
};

/// Enlace de WhatsApp con el mensaje listo (versión de la app y escala en uso). El usuario lo ve
/// y decide si lo envía.
Uri enlaceWhatsApp({required MotivoSoporte motivo, String? version, String? escala}) {
  final partes = [
    'Hola, escribo desde StudySmart.',
    '${textosMotivo[motivo]}:',
    '',
    '',
    '—',
    if (version != null) 'Versión de StudySmart: $version',
    if (escala != null) 'Escala: $escala',
  ];
  return Uri.https('wa.me', '/$numeroSoporte', {'text': partes.join('\n')});
}

class SoportePage extends ConsumerStatefulWidget {
  const SoportePage({super.key});

  @override
  ConsumerState<SoportePage> createState() => _SoportePageState();
}

class _SoportePageState extends ConsumerState<SoportePage> {
  MotivoSoporte _motivo = MotivoSoporte.problema;

  Future<void> _abrir() async {
    final v = ref.read(versionProvider).value;
    final uri = enlaceWhatsApp(
      motivo: _motivo,
      version: v == null ? null : '${v.$1} (${v.$2})',
      escala: ref.read(esquemaActivoProvider).nombre,
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir WhatsApp. Escríbenos al $numeroSoporteVisible.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Soporte')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(child: LogoStudySmart(tamano: 84)),
          const SizedBox(height: 16),
          Text('¿Necesitas ayuda?', textAlign: TextAlign.center, style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
            'Escríbenos por WhatsApp y te respondemos personalmente. El mensaje sale con la versión de StudySmart y '
            'tu escala de calificación; puedes editarlo antes de enviarlo.',
            textAlign: TextAlign.center,
            style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          Text('¿Sobre qué es?', style: t.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in MotivoSoporte.values)
              ChoiceChip(label: Text(textosMotivo[m]!), selected: _motivo == m, onSelected: (_) => setState(() => _motivo = m)),
          ]),
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: const Color(0xFF04210F),
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: _abrir,
            icon: const Icon(Icons.chat),
            label: const Text('Escribir por WhatsApp'),
          ),
          const SizedBox(height: 8),
          Text(numeroSoporteVisible, textAlign: TextAlign.center, style: t.textTheme.bodySmall),
          const SizedBox(height: 28),
          Text('Antes de escribir, quizá te sirva', style: t.textTheme.titleSmall),
          const _Faq('Mi universidad usa otra escala',
              'En Ajustes › Escala de calificación › Personalizar creas la tuya: rango, nota aprobatoria, cortes y componentes con sus porcentajes.'),
          const _Faq('¿Qué tan confiable es el riesgo?',
              'Es una estimación de un modelo entrenado con datos simulados. Úsalo para priorizar, no como veredicto.'),
          const _Faq('¿Se pierden mis notas si cambio de escala?',
              'No. Las notas se guardan por escala: si vuelves a la anterior, siguen ahí.'),
        ],
      ),
    );
  }
}

class _Faq extends StatelessWidget {
  const _Faq(this.pregunta, this.respuesta);
  final String pregunta, respuesta;

  @override
  Widget build(BuildContext context) => ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(pregunta, style: const TextStyle(fontWeight: FontWeight.w600)),
        childrenPadding: const EdgeInsets.only(bottom: 12),
        expandedAlignment: Alignment.centerLeft,
        children: [Text(respuesta)],
      );
}
