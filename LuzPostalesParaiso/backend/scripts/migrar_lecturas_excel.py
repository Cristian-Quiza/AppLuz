"""Carga el histórico de lecturas del Excel (consumo 2024-01 a 2026-02) usando la lógica de la app.

- Crea la configuración base de cada mes (valores de MigracionExcel/CONFIGURACION_MENSUAL.xlsx).
- Carga las lecturas en orden: solo la primera de cada casa lleva lectura_anterior; las demás
  las encadena el sistema. La app calcula y crea la factura de cada mes.
- No toca 2026-03 en adelante: se desactiva el recálculo en cascada hacia meses siguientes.

Modo prueba por defecto (todo en una transacción que se revierte). Escribe solo con --apply.
    python scripts/migrar_lecturas_excel.py            # dry-run
    python scripts/migrar_lecturas_excel.py --apply
"""
import argparse
import csv
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from sqlalchemy.orm import Session  # noqa: E402

from app.db.database import engine  # noqa: E402
from app.models.models import Factura, Vivienda  # noqa: E402
from app.schemas.schemas import LecturaCreate  # noqa: E402
from app.services.configuracion_service import ConfiguracionService  # noqa: E402
from app.services.factura_service import FacturaService  # noqa: E402

MIGRACION = Path(__file__).resolve().parents[3] / "MigracionExcel"
USUARIO_ID = 1  # admin

# (anio, mes) de la configuración = mes de la hoja del Excel (mes de cobro).
# CREAR: precio_sub, precio_pleno, toma_lectura, alumbrado. Seguridad no viene en el Excel -> 0.
CREAR = {
    (2024, 2): ("332.61", "821.57", "3500", "0"),
    (2024, 3): ("332.61", "821.57", "3500", "0"),
    (2024, 4): ("338.59", "821.57", "3500", "1400"),
    (2024, 6): ("338.59", "821.57", "3500", "1400"),
    (2024, 7): ("338.59", "821.57", "3500", "1400"),
    (2024, 8): ("338.59", "821.57", "3500", "1400"),
    (2024, 9): ("344.84", "821.57", "3500", "2000"),
    (2024, 10): ("344.84", "821.57", "3500", "1400"),
    (2024, 11): ("345.68", "821.57", "3500", "2000"),
    (2024, 12): ("345.22", "862", "3500", "2000"),
    (2025, 1): ("346.16", "842", "3500", "2000"),
    (2025, 2): ("347.74", "861", "4000", "2000"),
    (2025, 3): ("351", "861", "4000", "2000"),
    (2025, 4): ("354", "861", "4000", "2000"),
    (2025, 5): ("356", "861", "4000", "2000"),
    (2025, 6): ("359", "861", "4000", "2000"),
    (2025, 7): ("360", "861", "4000", "2000"),
}
# CORREGIR: solo los precios; los cargos fijos que ya tiene la app se dejan.
CORREGIR = {
    (2025, 9): ("360.71", "810"),
    (2025, 10): ("362.38", "824"),
    (2025, 12): ("364.23", "824"),
    (2026, 1): ("364.49", "840"),
    (2026, 2): ("364.49", "805"),
    (2026, 3): ("365.45", "783"),
}


def set_config(db, clave, valor, anio, mes):
    """Idempotente: solo escribe si el valor activo del periodo es distinto."""
    periodo = str(mes).zfill(2)
    actual = ConfiguracionService.get_configuracion_periodo(db, clave, anio, periodo)
    if actual and actual.valor == valor:
        return False
    ConfiguracionService.set_configuracion(db, clave, valor, "Migración histórico Excel", anio, periodo)
    return True


def cargar_configuracion(db):
    cambios = 0
    for (anio, mes), (sub, pleno, toma, alumbrado) in CREAR.items():
        for clave, valor in (
            ("precio_kwh_subsidiado", sub),
            ("precio_kwh_sin_subsidio", pleno),
            ("limite_subsidio", "184"),
            ("costo_toma_lectura", toma),
            ("costo_alumbrado", alumbrado),
            ("costo_seguridad", "0"),
        ):
            cambios += set_config(db, clave, valor, anio, mes)
    for (anio, mes), (sub, pleno) in CORREGIR.items():
        cambios += set_config(db, "precio_kwh_subsidiado", sub, anio, mes)
        cambios += set_config(db, "precio_kwh_sin_subsidio", pleno, anio, mes)
    return cambios


def cargar_lecturas(db):
    filas = list(csv.DictReader(open(MIGRACION / "lecturas.csv", encoding="utf-8-sig")))
    filas = [f for f in filas if not f["revision_manual"].strip()]
    filas.sort(key=lambda f: (int(f["vivienda_id"]), int(f["ano_consumo"]), int(f["mes_consumo"])))

    activas = {v.id for v in db.query(Vivienda).filter(Vivienda.estado == "activo")}
    comparacion, omitidas, cortes = [], defaultdict(int), []
    ultima_actual = {}

    for f in filas:
        viv, ano, mes = int(f["vivienda_id"]), int(f["ano_consumo"]), int(f["mes_consumo"])
        if viv not in activas:
            omitidas[f"viv {viv} inactiva"] += 1
            continue
        if not f["lectura_actual"].strip() or (viv not in ultima_actual and not f["lectura_anterior"].strip()):
            omitidas[f"viv {viv} {ano}-{mes:02d} sin lectura (Excel ${f['valor_cobrado_excel']})"] += 1
            continue
        if not f["lectura_anterior"].strip():
            f["lectura_anterior"] = str(ultima_actual[viv])
        anterior_csv, actual = float(f["lectura_anterior"]), float(f["lectura_actual"])
        previa = ultima_actual.get(viv)
        # Primera lectura de la casa: va la anterior del Excel. Después la encadena el sistema,
        # salvo que el Excel tenga un corte (anterior != actual del mes previo).
        if previa is None:
            anterior = anterior_csv
        elif abs(previa - anterior_csv) > 0.001:
            anterior = anterior_csv
            cortes.append((viv, ano, mes, previa, anterior_csv))
        else:
            anterior = None
        try:
            FacturaService.create_lectura(
                db,
                LecturaCreate(vivienda_id=viv, ano=ano, mes=mes, lectura_anterior=anterior,
                              lectura_actual=actual, estado="facturada"),
                USUARIO_ID,
            )
        except ValueError as e:  # validación de la app (p. ej. actual < anterior); se lanza antes de escribir
            omitidas[f"viv {viv} {ano}-{mes:02d} rechazada: {e} (Excel ${f['valor_cobrado_excel']})"] += 1
            continue
        ultima_actual[viv] = actual
        print(f"  viv {viv} {ano}-{mes:02d} ok", flush=True)

        factura = FacturaService.get_factura_by_periodo(db, viv, ano, mes)
        app = round(float(factura.subtotal), 0) if factura else None
        excel = float(f["valor_cobrado_excel"] or 0)
        comparacion.append({
            "vivienda_id": viv, "ano_consumo": ano, "mes_consumo": mes,
            "periodo_excel": f["periodo_excel"], "consumo_excel": f["consumo"],
            "consumo_app": factura.consumo if factura else "",
            "valor_cobrado_excel": excel, "subtotal_app": "" if app is None else app,
            "diferencia": "" if app is None else app - excel,
            "cargos_app": "" if not factura else (factura.cargo_toma_lectura or 0) + (factura.cargo_alumbrado or 0)
            + (factura.cargo_seguridad or 0) + (factura.cargo_administracion or 0),
            "nota": "" if factura else "sin factura (consumo bajo el mínimo, se acumula)",
        })
    return comparacion, omitidas, cortes


def resumen(comparacion, omitidas, cortes):
    con = [c for c in comparacion if c["subtotal_app"] != ""]
    exactas = [c for c in con if abs(c["diferencia"]) < 1]
    chicas = [c for c in con if 1 <= abs(c["diferencia"]) <= 2000]
    grandes = [c for c in con if abs(c["diferencia"]) > 2000]
    print(f"\nLecturas cargadas: {len(comparacion)}  | con factura: {len(con)}  | sin factura: {len(comparacion) - len(con)}")
    print(f"Filas omitidas: {sum(omitidas.values())}")
    for motivo, n in omitidas.items():
        print(f"  {motivo}: {n}")
    print(f"Cortes de cadena en el Excel (se usó la anterior del Excel): {len(cortes)}")
    for c in cortes:
        print(f"  viv {c[0]} {c[1]}-{c[2]:02d}: actual previa {c[3]} vs anterior Excel {c[4]}")
    print(f"\nComparación subtotal app vs valor_cobrado_excel:")
    print(f"  iguales (<$1): {len(exactas)} | diferencia $1-$2.000: {len(chicas)} | más de $2.000: {len(grandes)}")
    print(f"  total Excel ${sum(c['valor_cobrado_excel'] for c in con):,.0f} | total app ${sum(c['subtotal_app'] for c in con):,.0f}")

    por_mes = defaultdict(lambda: [0, 0.0, 0.0, 0])
    for c in con:
        m = por_mes[(c["ano_consumo"], c["mes_consumo"], c["periodo_excel"])]
        m[0] += 1; m[1] += c["valor_cobrado_excel"]; m[2] += c["subtotal_app"]; m[3] += abs(c["diferencia"]) < 1
    print("\n  consumo  hoja           casas  iguales   total Excel     total app    diferencia")
    for (a, m, p), (n, ex, ap, ig) in sorted(por_mes.items()):
        print(f"  {a}-{m:02d}  {p:<14} {n:>5} {ig:>8} {ex:>13,.0f} {ap:>13,.0f} {ap - ex:>13,.0f}")

    print("\n  15 diferencias más grandes:")
    for c in sorted(grandes, key=lambda c: -abs(c["diferencia"]))[:15]:
        print(f"  viv {c['vivienda_id']:>3} {c['ano_consumo']}-{c['mes_consumo']:02d} consumo {c['consumo_excel']}/{c['consumo_app']}"
              f"  Excel {c['valor_cobrado_excel']:>9,.0f}  app {c['subtotal_app']:>9,.0f}  dif {c['diferencia']:>9,.0f}  cargos app {c['cargos_app']}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--apply", action="store_true", help="Escribe en la base (por defecto solo prueba)")
    parser.add_argument("--solo-lecturas", action="store_true",
                        help="No toca la configuración (para recalcular facturas después de corregirla en la app)")
    args = parser.parse_args()

    # Los servicios hacen commit(); con create_savepoint cada commit es un savepoint
    # y todo queda en una sola transacción que se confirma o revierte al final.
    FacturaService.cascade_recalcular_meses_siguientes = staticmethod(lambda *a, **k: 0)
    with engine.connect() as conn:
        trans = conn.begin()
        db = Session(bind=conn, join_transaction_mode="create_savepoint")
        def control():  # facturas del sistema nuevo: no deben cambiar
            fs = db.query(Factura).filter(Factura.ano * 100 + Factura.mes >= 202603).all()
            return len(fs), round(sum(f.total or 0 for f in fs), 2), round(sum(f.lectura_anterior or 0 for f in fs), 2)

        try:
            antes = control()
            if not args.solo_lecturas:
                print(f"Configuraciones escritas: {cargar_configuracion(db)}", flush=True)
            # La configuración ya no cambia: se cachea la tarifa por mes (evita ~20 consultas por lectura).
            tarifa_original, cache = FacturaService.get_tarifa_efectiva, {}
            FacturaService.get_tarifa_efectiva = staticmethod(
                lambda db_, a, m: cache[(a, m)] if (a, m) in cache else cache.setdefault((a, m), tarifa_original(db_, a, m))
            )
            comparacion, omitidas, cortes = cargar_lecturas(db)
            despues = control()
            print(f"(control) facturas 2026-03+ antes {antes} / después {despues}")
            if antes != despues:
                raise RuntimeError("Se modificaron facturas de 2026-03 en adelante; se revierte todo")
        except Exception:
            trans.rollback()
            raise
        sufijo = "aplicada" if args.apply else "dryrun"
        salida = MIGRACION / f"comparacion_lecturas_{sufijo}.csv"
        with open(salida, "w", newline="", encoding="utf-8-sig") as fh:
            w = csv.DictWriter(fh, fieldnames=list(comparacion[0].keys()))
            w.writeheader(); w.writerows(comparacion)
        resumen(comparacion, omitidas, cortes)
        if args.apply:
            trans.commit()
            print(f"\nAPLICADO. Detalle en {salida}")
        else:
            trans.rollback()
            print(f"\nDRY-RUN: no se guardó nada. Detalle en {salida}")


if __name__ == "__main__":
    main()
