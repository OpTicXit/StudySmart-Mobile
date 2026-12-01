"""Exporta el modelo de riesgo de StudySmart (escritorio) a un formato que lee la app móvil.

    pip install -r tools/requirements.txt
    python tools/exportar_modelo.py --studysmart ../StudySmart

Genera:
  assets/modelo/meta.json        imputación, one-hot, K-Means, importancias y umbral
  assets/modelo/bosques.bin.gz   los Random Forest (clasificadores y regresores) en binario
  test/fixtures/casos_python.json  casos de referencia con las predicciones de Python
                                   (las pruebas de Dart deben dar lo mismo)

Formato de bosques.bin (little endian, luego gzip):
  "SSRF" u32 version=1 u32 n_bosques
  por bosque: u8 len + nombre utf-8, u8 tipo (0=clasificador, 1=regresor), u32 n_arboles
  por árbol:  u32 n_nodos y, por nodo en orden (preorden de sklearn, hijo izquierdo = i + 1):
              i16 feature; si feature >= 0: f64 umbral, u32 hijo_derecho; si es hoja: f64 valor
              (valor = proporción de la clase "riesgo" en clasificadores, media en regresores)
"""
import argparse
import gzip
import json
import random
import struct
import sys
import warnings
from pathlib import Path

import numpy as np

warnings.filterwarnings("ignore")
RAIZ = Path(__file__).resolve().parents[1]


def exportar_arbol(buf: bytearray, arbol, clasificador: bool):
    t = arbol.tree_
    n = t.node_count
    if clasificador:
        tot = t.value[:, 0, :].sum(axis=1)
        valores = t.value[:, 0, 1] / tot
    else:
        valores = t.value[:, 0, 0]
    buf += struct.pack("<I", n)
    for i in range(n):
        izq, der = int(t.children_left[i]), int(t.children_right[i])
        if izq == -1:
            buf += struct.pack("<hd", -1, float(valores[i]))
        else:
            assert izq == i + 1, "se esperaba el hijo izquierdo en i + 1"
            buf += struct.pack("<hdI", int(t.feature[i]), float(t.threshold[i]), der)


def kmeans_params(pipe):
    imp, esc, cl = pipe.steps[0][1], pipe.steps[1][1], pipe.steps[2][1]
    return {"medianas": imp.statistics_.tolist(), "media": esc.mean_.tolist(),
            "escala": esc.scale_.tolist(), "centroides": cl.km_.cluster_centers_.tolist()}


def exportar(paquete, nombres_clusters_fn, HABITOS):
    meta = {"version": 1, "tipo": paquete["tipo"], "umbral_prob": float(paquete["umbral_prob"]),
            "accionables": list(paquete["accionables"]),
            "ref_train": {"median": paquete["ref_train"].loc["median"].to_dict(),
                          "std": paquete["ref_train"].loc["std"].to_dict()},
            "nombres_clusters": {str(k): v for k, v in nombres_clusters_fn(paquete["kmeans"]).items()},
            "habitos": list(HABITOS), "kmeans": kmeans_params(paquete["kmeans"]), "etapas": []}
    buf = bytearray(b"SSRF") + struct.pack("<II", 1, 0)
    n_bosques = 0
    for etapa, m in sorted(paquete["etapas"].items()):
        ct = m["clf"].named_steps["prep"]
        nt = ct.named_transformers_
        num_cols = next(cols for nom, _, cols in ct.transformers_ if nom == "num")
        cat_cols = next(cols for nom, _, cols in ct.transformers_ if nom == "cat")
        km = nt["km"]
        e = {"etapa": etapa, "features": list(m["features"]), "num": list(num_cols),
             "imputer_num": nt["num"].statistics_.tolist(),
             "cat": {c: [str(x) for x in cats] for c, cats in zip(cat_cols, nt["cat"].categories_)},
             "km": kmeans_params(km), "km_categorias": [int(x) for x in km.steps[-1][1].categories_[0]],
             "importancia": {k: float(v) for k, v in m["importancia"].items()},
             "siguiente": m["siguiente"], "bosques": {}}
        for clave in ("clf", "reg_final", "reg_siguiente"):
            pipe = m[clave]
            if pipe is None:
                e["bosques"][clave] = None
                continue
            # todos los pipelines de una etapa deben compartir el mismo preprocesado
            ct2 = pipe.named_steps["prep"]
            assert np.allclose(ct2.named_transformers_["num"].statistics_, nt["num"].statistics_)
            est = pipe.named_steps["clf"]
            nombre = f"e{etapa}_{clave}"
            clasif = clave == "clf"
            if clasif:
                assert list(est.classes_) == [0, 1]
            nb = nombre.encode()
            buf += struct.pack("<B", len(nb)) + nb + struct.pack("<BI", 0 if clasif else 1, len(est.estimators_))
            for arbol in est.estimators_:
                exportar_arbol(buf, arbol, clasif)
            e["bosques"][clave] = nombre
            n_bosques += 1
        meta["etapas"].append(e)
    struct.pack_into("<I", buf, 8, n_bosques)
    return meta, bytes(buf)


ASIGS = ["Calculo Diferencial", "Bases de Datos", "Algebra Lineal", "Ingles", "Programacion I",
         "Cálculo integral", "Materia inventada", None]


def caso_aleatorio(rng: random.Random, ESQUEMAS):
    nombre_esq = rng.choice(list(ESQUEMAS))
    esq = ESQUEMAS[nombre_esq]
    reg = {}
    campos = {
        "semestre": lambda: rng.randint(1, 10), "dificultad_asignatura": lambda: rng.randint(1, 5),
        "trabaja": lambda: rng.randint(0, 1), "asignaturas_reprobadas_previas": lambda: rng.randint(0, 6),
        "horas_estudio_semana": lambda: round(rng.uniform(0, 20), 1), "asistencia_pct": lambda: rng.randint(40, 100),
        "inasistencias": lambda: rng.randint(0, 15), "actividades_completadas_pct": lambda: rng.randint(20, 100),
        "ejercicios_correctos_pct": lambda: rng.randint(5, 100), "comprension_tema": lambda: rng.randint(1, 5),
        "horas_sueno": lambda: round(rng.uniform(4, 9), 1), "dias_a_proxima_evaluacion": lambda: rng.randint(1, 30),
        "jornada": lambda: rng.choice(["diurna", "nocturna"]),
    }
    for c, f in campos.items():
        if rng.random() < 0.8:
            reg[c] = f()
    a = rng.choice(ASIGS)
    if a is not None:
        reg["asignatura"] = a
    if a == "Cálculo integral" and rng.random() < 0.5:
        reg["asignatura_modelo"] = "Calculo Diferencial"

    def nota():
        if esq.letras:
            return rng.choice(list(esq.letras))
        return round(rng.uniform(esq.minimo, esq.maximo), 2)

    notas = {}
    for c in esq.cortes:
        r = rng.random()
        if r < 0.35:
            continue
        comps = (esq.componentes or {}).get(c)
        if comps and rng.random() < 0.7:
            d = {}
            for k in comps:
                if rng.random() < 0.75:
                    n = rng.randint(1, 3)
                    vals = [nota() if rng.random() < 0.8 else None for _ in range(n)]
                    d[k] = vals if n > 1 else vals[0]
            notas[c] = d
        else:
            notas[c] = nota()
    umbral = rng.choice([None, 0.3, 0.5, 0.7])
    return reg, notas, nombre_esq, umbral


def generar_casos(paquete, rec, n, semilla=7):
    rng = random.Random(semilla)
    casos = []
    while len(casos) < n:
        reg, notas, nombre_esq, umbral = caso_aleatorio(rng, rec.ESQUEMAS)
        esq = rec.ESQUEMAS[nombre_esq]
        if len(casos) < 8:  # etapa 0: sin notas (alerta temprana)
            notas = {}
        elif len(casos) < 10:  # asignatura terminada: la nota final ya está definida
            notas = {c: esq.desde_ref(rng.uniform(1.5, 4.5)) if not esq.letras else rng.choice(list(esq.letras))
                     for c in esq.cortes}
        out = rec.recomendar(reg, notas, nombre_esq, umbral)
        # valores sin redondear de los bosques para comparar con más precisión
        conocidos = esq.conocidos(notas)
        etapa = min(len(conocidos), 2)
        m = paquete["etapas"][etapa]
        X = rec._a_features(reg, [esq.a_ref(v) for v in conocidos.values()])[m["features"]]
        crudo = {"prob": float(m["clf"].predict_proba(X)[0, 1]),
                 "reg_final_ref": float(m["reg_final"].predict(X)[0]),
                 "reg_siguiente_ref": None if m["reg_siguiente"] is None else float(m["reg_siguiente"].predict(X)[0]),
                 "cluster": int(paquete["kmeans"].transform(X[rec.HABITOS])[0, 0])}
        casos.append({"registro": reg, "notas": notas, "esquema": nombre_esq, "umbral": umbral,
                      "crudo": crudo, "salida": out})
    return casos


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--studysmart", required=True, help="ruta al repo StudySmart (escritorio)")
    ap.add_argument("--casos", type=int, default=40, help="casos de referencia para las pruebas (0 = no generar)")
    args = ap.parse_args()
    src = Path(args.studysmart).resolve() / "src"
    sys.path.insert(0, str(src))
    import joblib
    import recomendar as rec
    from features import HABITOS
    from modelo import nombres_clusters

    paquete = joblib.load(src.parent / "models/modelo_riesgo.joblib")
    meta, binario = exportar(paquete, nombres_clusters, HABITOS)
    destino = RAIZ / "assets/modelo"
    destino.mkdir(parents=True, exist_ok=True)
    (destino / "meta.json").write_text(json.dumps(meta, ensure_ascii=False, indent=1), encoding="utf-8")
    (destino / "bosques.bin.gz").write_bytes(gzip.compress(binario, 9, mtime=0))
    print(f"meta.json y bosques.bin.gz ({len(binario) / 1e6:.1f} MB sin comprimir)")
    if args.casos:
        casos = generar_casos(paquete, rec, args.casos)
        f = RAIZ / "test/fixtures/casos_python.json"
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text(json.dumps(casos, ensure_ascii=False, indent=1), encoding="utf-8")
        print(f"{len(casos)} casos de referencia en {f.relative_to(RAIZ)}")


if __name__ == "__main__":
    main()
