import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studysmart/app.dart';
import 'package:studysmart/data/cargador_modelo.dart';
import 'package:studysmart/domain/entidades/ajustes.dart';
import 'package:studysmart/domain/entidades/materia.dart';
import 'package:studysmart/domain/repositorios.dart';
import 'package:studysmart/domain/riesgo/modelo_riesgo.dart';
import 'package:studysmart/presentation/providers.dart';

late ModeloRiesgo _modelo;

Future<MateriasEnMemoria> _montar(
  WidgetTester tester, {
  List<Materia> materias = const [],
  Ajustes ajustes = const Ajustes(onboardingVisto: true),
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
  final repo = MateriasEnMemoria(materias);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      repoMateriasProvider.overrideWithValue(repo),
      repoAjustesProvider.overrideWithValue(AjustesEnMemoria(ajustes)),
      modeloProvider.overrideWith((ref) => _modelo),
    ],
    child: const StudySmartApp(),
  ));
  await tester.pumpAndSettle();
  return repo;
}

/// Desplaza la lista vertical visible hasta que aparezca `f`.
Future<void> _ver(WidgetTester tester, Finder f, {bool arriba = false}) async {
  final lista = find
      .byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down)
      .hitTestable()
      .first;
  await tester.dragUntilVisible(f, lista, Offset(0, arriba ? 250 : -250));
  await tester.pumpAndSettle();
}

Materia _materia(String id, String nombre, Map<String, dynamic> notas, Map<String, num> habitos) => Materia(
      id: id,
      nombre: nombre,
      semestre: 2,
      dificultad: 4,
      habitos: habitos,
      notasPorEsquema: {'0-5 (3 cortes 30/30/40)': notas},
      creada: DateTime(2026, 1, int.parse(id)),
    );

const _simple = Ajustes(onboardingVisto: true, esquema: '0-5 (3 cortes 30/30/40)');

void main() {
  setUpAll(() {
    _modelo = modeloDesdeBytes(File(rutaMeta).readAsStringSync(), File(rutaBosques).readAsBytesSync());
  });

  testWidgets('el onboarding tiene 3 pantallas y lleva al inicio', (tester) async {
    await _montar(tester, ajustes: const Ajustes());
    expect(find.text('Sabe cuánto necesitas'), findsOneWidget);
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(find.text('Detecta el riesgo a tiempo'), findsOneWidget);
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(find.text('Tus datos se quedan aquí'), findsOneWidget);
    await tester.tap(find.text('Empezar'));
    await tester.pumpAndSettle();
    expect(find.text('Agrega tu primera asignatura'), findsOneWidget);
  });

  testWidgets('agregar una asignatura personalizada', (tester) async {
    final repo = await _montar(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Agregar asignatura'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Otra'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre de la asignatura'), 'Química');
    await tester.pump();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(repo.todas().single.nombre, 'Química');
    expect(find.text('Química'), findsWidgets);
    expect(find.text('Cuánto necesito'), findsOneWidget);
    expect(find.text('Predicción'), findsOneWidget);
  });

  testWidgets('cuánto necesito y riesgo con notas existentes', (tester) async {
    await _montar(tester, ajustes: _simple, materias: [
      _materia('1', 'Cálculo', {'Corte 1': 2.0, 'Corte 2': 3.0}, {}),
    ]);
    // (3 - 0.6 - 0.9) / 0.4 = 3.75
    expect(find.text('3.75'), findsWidgets);
    expect(find.textContaining('%'), findsWidgets);
  });

  testWidgets('escribir una nota recalcula lo que se necesita', (tester) async {
    final repo = await _montar(tester, ajustes: _simple, materias: [_materia('1', 'Física', {}, {})]);
    expect(find.text('3.00'), findsWidgets); // sin notas se necesita la aprobatoria
    await _ver(tester, find.widgetWithText(TextField, 'Nota del corte'));
    await tester.enterText(find.widgetWithText(TextField, 'Nota del corte').first, '5');
    await tester.pumpAndSettle();
    // (3 - 1.5) / 0.7 = 2.142857…
    await _ver(tester, find.text('2.14'), arriba: true);
    expect(find.text('2.14'), findsWidgets);
    expect(repo.todas().single.notas('0-5 (3 cortes 30/30/40)')['Corte 1'], 5.0);
  });

  testWidgets('una nota fuera de la escala muestra error y no se guarda', (tester) async {
    final repo = await _montar(tester, ajustes: _simple, materias: [_materia('1', 'Física', {}, {})]);
    await _ver(tester, find.widgetWithText(TextField, 'Nota del corte'));
    await tester.enterText(find.widgetWithText(TextField, 'Nota del corte').first, '7');
    await tester.pump();
    expect(find.text('Entre 0 y 5'), findsOneWidget);
    expect(repo.todas().single.notas('0-5 (3 cortes 30/30/40)'), isEmpty);
  });

  testWidgets('Mis materias ordena de mayor a menor riesgo', (tester) async {
    await _montar(tester, ajustes: _simple, materias: [
      _materia('1', 'Bases de Datos', {'Corte 1': 4.6, 'Corte 2': 4.4},
          {'ejercicios_correctos_pct': 85, 'comprension_tema': 5, 'asistencia_pct': 98}),
      _materia('2', 'Cálculo Diferencial', {'Corte 1': 1.8, 'Corte 2': 2.1},
          {'ejercicios_correctos_pct': 20, 'comprension_tema': 1, 'asistencia_pct': 60}),
    ]);
    await tester.tap(find.text('Mis materias').last);
    await tester.pumpAndSettle();
    final y1 = tester.getTopLeft(find.text('Cálculo Diferencial').last).dy;
    final y2 = tester.getTopLeft(find.text('Bases de Datos').last).dy;
    expect(y1, lessThan(y2));
    expect(find.text('Alto'), findsWidgets);
  });

  testWidgets('Recomendaciones muestra la prioridad de la materia en riesgo', (tester) async {
    await _montar(tester, ajustes: _simple, materias: [
      _materia('1', 'Cálculo Diferencial', {'Corte 1': 1.8, 'Corte 2': 2.1}, {'ejercicios_correctos_pct': 20}),
    ]);
    await tester.tap(find.text('Consejos'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Prioriza Cálculo Diferencial'), findsOneWidget);
    expect(find.textContaining('Practica más ejercicios'), findsOneWidget);
  });

  testWidgets('Ajustes cambia el tema a oscuro', (tester) async {
    await _montar(tester);
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await _ver(tester, find.text('Oscuro'));
    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets('el editor de escalas valida que los pesos sumen 100 %', (tester) async {
    await _montar(tester);
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escala de calificación'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Personalizar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Peso %').first, '50');
    await tester.pump();
    await _ver(tester, find.text('Guardar y usar esta escala'));
    await tester.tap(find.text('Guardar y usar esta escala'));
    await tester.pumpAndSettle();
    expect(find.text('Los pesos de los cortes deben sumar 100 %'), findsOneWidget);
  });
}
