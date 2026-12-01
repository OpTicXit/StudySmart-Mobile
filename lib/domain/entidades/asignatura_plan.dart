class AsignaturaPlan {
  const AsignaturaPlan({
    required this.semestre,
    required this.nombre,
    required this.dificultad,
    this.equivalente,
  });

  final int semestre;
  final String nombre;

  /// 1 (fácil) a 5 (muy difícil).
  final int dificultad;

  /// Nombre de la asignatura en los datos de entrenamiento del modelo.
  final String? equivalente;
}
