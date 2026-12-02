import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../comun/logo.dart';
import '../providers.dart';

class _Paso {
  const _Paso(this.icono, this.titulo, this.texto);
  final IconData icono;
  final String titulo;
  final String texto;
}

const _pasos = [
  _Paso(Icons.calculate_rounded, 'Sabe cuánto necesitas',
      'Ingresa tus notas y StudySmart te dice qué nota necesitas en lo que falta para aprobar, en tu escala: 0-5, 0-10, 0-20, 0-100 o letras.'),
  _Paso(Icons.insights_rounded, 'Detecta el riesgo a tiempo',
      'Un modelo entrenado con datos de estudiantes estima tu riesgo de perder cada materia y tu nota final prevista.'),
  _Paso(Icons.lock_rounded, 'Tus datos se quedan aquí',
      'Funciona sin internet y sin cuentas. Tus notas solo se guardan en este teléfono y puedes borrarlas cuando quieras.'),
];

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _control = PageController();
  int _pagina = 0;
  bool _guiado = false;

  void _terminar() =>
      ref.read(ajustesProvider.notifier).actualizar((a) => a.copyWith(onboardingVisto: true, modoGuiado: _guiado));

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ultima = _pagina == _pasos.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Row(children: [
                const LogoStudySmart(tamano: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('StudySmart',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                ),
                TextButton(onPressed: _terminar, child: const Text('Saltar')),
              ]),
            ),
            Expanded(
              child: PageView.builder(
                controller: _control,
                itemCount: _pasos.length,
                onPageChanged: (i) => setState(() => _pagina = i),
                itemBuilder: (_, i) {
                  final p = _pasos[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(color: cs.primaryContainer, shape: BoxShape.circle),
                          child: Icon(p.icono, size: 72, color: cs.primary),
                        ),
                        const SizedBox(height: 40),
                        Text(p.titulo,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 16),
                        Text(p.texto,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant)),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pasos.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.all(4),
                    width: i == _pagina ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _pagina ? cs.secondary : cs.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              child: ultima
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: SwitchListTile(
                        secondary: const Icon(Icons.assistant_outlined),
                        title: const Text('Activar modo guiado'),
                        subtitle: const Text('Consejos en cada pantalla y un asistente paso a paso.'),
                        value: _guiado,
                        onChanged: (v) => setState(() => _guiado = v),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  onPressed: ultima
                      ? _terminar
                      : () => _control.nextPage(
                          duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic),
                  child: Text(ultima ? 'Empezar' : 'Siguiente'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
