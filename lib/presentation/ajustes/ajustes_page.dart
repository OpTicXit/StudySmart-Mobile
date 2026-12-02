import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/formato.dart';
import '../../domain/entidades/ajustes.dart';
import '../../data/actualizaciones.dart';
import '../guiado/asistente_page.dart';
import '../novedades/novedades_page.dart';
import '../providers.dart';
import '../soporte/soporte_page.dart';
import 'esquema_editor_page.dart';

const urlPrivacidad = 'https://opticxit.github.io/StudySmart-Mobile/privacy.html';

class AjustesPage extends ConsumerWidget {
  const AjustesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(ajustesProvider);
    final n = ref.read(ajustesProvider.notifier);
    final t = Theme.of(context);
    Widget titulo(String s) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
          child: Text(s, style: t.textTheme.titleSmall?.copyWith(color: t.colorScheme.primary)),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          titulo('Ayuda'),
          SwitchListTile(
            secondary: const Icon(Icons.assistant_outlined),
            title: const Text('Modo guiado'),
            subtitle: const Text('Consejos en cada pantalla y un asistente paso a paso.'),
            value: a.modoGuiado,
            onChanged: (v) => n.actualizar((x) => x.copyWith(modoGuiado: v)),
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('Asistente'),
            subtitle: const Text('Te lleva paso a paso según lo que quieras hacer.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AsistentePage())),
          ),
          ListTile(
            leading: const Icon(Icons.support_agent),
            title: const Text('Soporte por WhatsApp'),
            subtitle: const Text(numeroSoporteVisible),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SoportePage())),
          ),
          titulo('Calificación'),
          ListTile(
            leading: const Icon(Icons.straighten),
            title: const Text('Escala de calificación'),
            subtitle: Text(a.esquemaActivo.nombre),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SelectorEsquemaPage())),
          ),
          ListTile(
            leading: const Icon(Icons.warning_amber_rounded),
            title: Text('Umbral de riesgo alto: ${pyPct(a.umbral)}'),
            subtitle: const Text('Una materia se marca en riesgo alto cuando la probabilidad lo supera. '
                'Más bajo = avisos más tempranos.'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Slider(
              value: a.umbral,
              min: 0.1,
              max: 0.9,
              divisions: 16,
              label: pyPct(a.umbral),
              onChanged: (v) => n.actualizar((x) => x.copyWith(umbral: v)),
            ),
          ),
          titulo('Tu perfil (lo usan todas tus materias)'),
          SwitchListTile(
            secondary: const Icon(Icons.work_outline),
            title: const Text('Trabajo mientras estudio'),
            value: a.perfil.trabaja,
            onChanged: (v) => n.actualizar((x) => x.copyWith(perfil: x.perfil.copyWith(trabaja: v))),
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Jornada'),
            trailing: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'diurna', label: Text('Diurna')),
                ButtonSegment(value: 'nocturna', label: Text('Nocturna')),
              ],
              selected: {a.perfil.jornada},
              onSelectionChanged: (s) =>
                  n.actualizar((x) => x.copyWith(perfil: x.perfil.copyWith(jornada: s.first))),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.history_edu),
            title: const Text('Materias reprobadas antes'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                tooltip: 'Restar',
                onPressed: a.perfil.reprobadasPrevias > 0
                    ? () => n.actualizar(
                        (x) => x.copyWith(perfil: x.perfil.copyWith(reprobadasPrevias: x.perfil.reprobadasPrevias - 1)))
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text('${a.perfil.reprobadasPrevias}', style: t.textTheme.titleMedium),
              IconButton(
                tooltip: 'Sumar',
                onPressed: a.perfil.reprobadasPrevias < 30
                    ? () => n.actualizar(
                        (x) => x.copyWith(perfil: x.perfil.copyWith(reprobadasPrevias: x.perfil.reprobadasPrevias + 1)))
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ]),
          ),
          titulo('Apariencia'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<ModoTema>(
              segments: const [
                ButtonSegment(value: ModoTema.sistema, label: Text('Sistema'), icon: Icon(Icons.brightness_auto)),
                ButtonSegment(value: ModoTema.claro, label: Text('Claro'), icon: Icon(Icons.light_mode)),
                ButtonSegment(value: ModoTema.oscuro, label: Text('Oscuro'), icon: Icon(Icons.dark_mode)),
              ],
              selected: {a.tema},
              onSelectionChanged: (s) => n.actualizar((x) => x.copyWith(tema: s.first)),
            ),
          ),
          titulo('Datos y privacidad'),
          ListTile(
            leading: const Icon(Icons.phonelink_lock),
            title: const Text('Tus datos no salen del teléfono'),
            subtitle: Text(esVarianteGithub
                ? 'Sin cuentas, sin anuncios ni analítica. Solo se conecta a GitHub para buscar actualizaciones.'
                : 'Sin cuentas, sin internet, sin anuncios ni analítica.'),
          ),
          ListTile(
            leading: const Icon(Icons.policy_outlined),
            title: const Text('Política de privacidad'),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => launchUrl(Uri.parse(urlPrivacidad), mode: LaunchMode.externalApplication),
          ),
          ListTile(
            leading: Icon(Icons.delete_forever, color: t.colorScheme.error),
            title: Text('Borrar todos los datos', style: TextStyle(color: t.colorScheme.error)),
            subtitle: const Text('Materias, notas, escalas personalizadas y ajustes.'),
            onTap: () => _borrarTodo(context, ref),
          ),
          titulo('Acerca de'),
          ListTile(
            leading: const Icon(Icons.system_update),
            title: const Text('Buscar actualizaciones'),
            subtitle: Text(switch (ref.watch(versionProvider).value) {
              (final v, final b) => 'Versión $v ($b)',
              null => 'Versión…',
            }),
            onTap: () => buscarActualizaciones(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.celebration_outlined),
            title: const Text('Novedades'),
            subtitle: const Text('Qué trae cada versión'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const NovedadesPage())),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Sobre las predicciones'),
            subtitle: Text('Son orientativas: el modelo se entrenó con datos simulados.'),
          ),
        ],
      ),
    );
  }

  Future<void> _borrarTodo(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Borrar todos los datos?'),
        content: const Text('Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Borrar')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(materiasProvider.notifier).borrarTodo();
    await ref.read(repoAjustesProvider).borrarTodo();
    // Se conserva el onboarding como visto para no volver a mostrarlo.
    await ref.read(ajustesProvider.notifier).actualizar((_) => const Ajustes(onboardingVisto: true));
    ref.read(seleccionProvider.notifier).set(null);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Datos borrados')));
    }
  }
}

/// Lista de escalas: predefinidas y personalizadas.
class SelectorEsquemaPage extends ConsumerWidget {
  const SelectorEsquemaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(ajustesProvider);
    final n = ref.read(ajustesProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Escala de calificación')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EsquemaEditorPage())),
        icon: const Icon(Icons.add),
        label: const Text('Personalizar'),
      ),
      body: RadioGroup<String>(
        groupValue: a.esquemaActivo.nombre,
        onChanged: (v) => n.actualizar((x) => x.copyWith(esquema: v)),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            for (final e in a.todosLosEsquemas.values)
              RadioListTile<String>(
                value: e.nombre,
                title: Text(e.nombre),
                subtitle: Text(
                  '${e.usaLetras ? 'Letras ${e.letras!.keys.join(' ')}' : '${pyG(e.minimo)} a ${pyG(e.maximo)}'}'
                  ' · aprueba con ${e.usaLetras ? e.aLetra(e.aprobatoria) : pyG(e.aprobatoria)}'
                  ' · ${e.cortes.entries.map((c) => '${c.key} ${pyPct(c.value)}').join(', ')}',
                ),
                secondary: e.personalizado
                    ? IconButton(
                        tooltip: 'Editar',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => Navigator.of(context)
                            .push(MaterialPageRoute(builder: (_) => EsquemaEditorPage(esquema: e))),
                      )
                    : null,
              ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Tus notas se guardan por escala: si cambias de escala, las de la otra no se pierden.'),
            ),
          ],
        ),
      ),
    );
  }
}
