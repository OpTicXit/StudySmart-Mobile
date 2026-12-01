<p align="center">
  <img src="store/graficos/grafico-funciones.png" alt="StudySmart" width="720">
</p>

<p align="center">
  <a href="https://github.com/OpTicXit/StudySmart-Mobile/actions/workflows/ci.yml"><img src="https://github.com/OpTicXit/StudySmart-Mobile/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/OpTicXit/StudySmart-Mobile/releases"><img src="https://img.shields.io/github/v/release/OpTicXit/StudySmart-Mobile?label=versi%C3%B3n" alt="Versión"></a>
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter" alt="Flutter">
  <img src="https://img.shields.io/badge/Android-7.0%2B%20(API%2024)-3DDC84?logo=android" alt="Android 7+">
  <img src="https://img.shields.io/badge/offline-100%25-1F2A5C" alt="Offline">
</p>

# StudySmart Mobile

Calculadora de nota necesaria y predicción de riesgo académico para Android, **100 % offline**.
Es la versión móvil de [StudySmart para escritorio](https://github.com/OpTicXit/StudySmart): la misma
calculadora y **el mismo modelo de Machine Learning**, portado a Dart con predicciones idénticas a las de Python.

**Google Play:** próximamente.

| Mi asignatura | Mis materias | Recomendaciones | Modo oscuro |
|---|---|---|---|
| <img src="store/capturas/01-mi-asignatura.png" width="200"> | <img src="store/capturas/02-mis-materias.png" width="200"> | <img src="store/capturas/03-recomendaciones.png" width="200"> | <img src="store/capturas/05-modo-oscuro.png" width="200"> |

## Funciones

- **Cuánto necesito:** nota necesaria en cada evaluación pendiente, por asignatura o por corte.
- **Escalas** 0-5, 0-10, 0-20, 0-100 y letras A-F, con cortes y componentes ponderados. También puedes crear escalas personalizadas.
- **Riesgo académico:** probabilidad de perder la materia, nota final prevista y notas previstas por corte.
- **Mis materias:** todas las materias ordenadas de mayor a menor riesgo.
- **Recomendaciones:** la misma lógica de `recomendar.py` (prioridad, hábitos por debajo de la mediana y perfil de estudio).
- **Privacidad:** sin cuentas, sin internet, sin anuncios ni analítica. Los datos se guardan con Hive en el teléfono.
- Material 3 con tema claro y oscuro, onboarding de 3 pantallas y app en español.

## Arquitectura

```mermaid
flowchart TB
  subgraph presentation["presentation (Flutter + Riverpod)"]
    UI["Pantallas<br/>Mi asignatura · Mis materias<br/>Recomendaciones · Ajustes"]
    P["providers.dart<br/>Notifier / FutureProvider"]
  end
  subgraph domain["domain (Dart puro, sin Flutter)"]
    E["calificacion/esquema.dart<br/>port de calificacion.py"]
    R["riesgo/recomendador.dart<br/>port de recomendar.py"]
    M["riesgo/modelo_riesgo.dart<br/>Random Forest + K-Means"]
    RP["repositorios.dart<br/>(contratos)"]
  end
  subgraph data["data"]
    H["repositorios_hive.dart<br/>Hive (JSON local)"]
    C["cargador_modelo.dart"]
    A[("assets/modelo<br/>meta.json + bosques.bin.gz")]
  end
  PY["tools/exportar_modelo.py<br/>(.joblib → JSON/binario)"] -.genera.-> A
  UI --> P --> R & E
  R --> M & E
  P --> RP
  H -.implementa.-> RP
  C --> A
  C --> M
```

### El modelo, sin internet

El modelo de escritorio es un **Random Forest de 300 árboles con perfiles K-Means**, en 3 etapas según los
cortes conocidos (8 bosques y unos 460 000 nodos). `tools/exportar_modelo.py` lo exporta desde el `.joblib` a:

- `assets/modelo/meta.json`: imputación por mediana, one-hot, K-Means, importancias y umbral.
- `assets/modelo/bosques.bin.gz` (2,4 MB): los árboles en binario.

`ModeloRiesgo` recorre los árboles en Dart con entradas en `float32`, igual que scikit-learn. Para que
los textos coincidan al carácter, el redondeo (`pyFixed`) y la suma (`pySum`, Neumaier, como `sum()` de
Python 3.12+) imitan a Python. `test/modelo_paridad_test.dart` compara **45 casos** generados con Python:
probabilidad (±1e-9), etapa, perfil, nota prevista y recomendaciones.

## Compilar

Requisitos: Flutter **3.50.1** (stable) y JDK 17.

```bash
flutter pub get
flutter analyze
flutter test
flutter build appbundle --release   # sin key.properties se firma con la clave de depuración
```

Regenerar el modelo y los casos de prueba (requiere el repo de escritorio al lado):

```bash
pip install -r tools/requirements.txt
python tools/exportar_modelo.py --studysmart ../StudySmart
```

Regenerar las capturas de la tienda: `tools/capturas.sh`.

## Publicación (CI/CD)

- **CI** (`.github/workflows/ci.yml`): `flutter analyze`, `flutter test` y compilación del AAB en cada push.
- **Release** (`.github/workflows/release.yml`): en cada tag `v*` compila el APK y el AAB firmados y los publica como Release.
  La firma se lee de los secretos `ANDROID_KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` y `KEY_PASSWORD`.
  El `versionCode` se calcula del tag (`v1.2.3` → `10203`).
- **APK de prueba** (`.github/workflows/prueba.yml`): se lanza a mano en *Actions → APK de prueba → Run workflow* y publica un APK en *Releases* como *pre-release* para instalarlo en el teléfono. Usa la clave de subida si los secretos existen; si no, la de depuración.

El keystore y las contraseñas **nunca** se suben al repositorio (ver `.gitignore`).

## Estructura

```
lib/
  core/          formato como Python, tema
  data/          Hive, cargador del modelo, plan de estudios
  domain/        esquemas de calificación, modelo de riesgo, recomendador, entidades
  presentation/  pantallas y providers (Riverpod)
assets/modelo/   modelo exportado
store/           textos, capturas y gráficos para Google Play
docs/            política de privacidad (GitHub Pages)
tools/           exportador del modelo y generador de capturas
```

---
© 2026 Miguel Ángel Martínez · Las predicciones son orientativas: el modelo se entrenó con datos simulados.
