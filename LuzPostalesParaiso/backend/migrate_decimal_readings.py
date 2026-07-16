from sqlalchemy import text

from app.db.database import engine


POSTGRES_ALTERS = [
    ("lecturas", ["lectura_anterior", "lectura_actual", "consumo"]),
    ("facturas", ["lectura_anterior", "lectura_actual", "consumo", "kwh_subsidiados", "kwh_excedente"]),
    ("facturacion_mensual", ["lectura_anterior", "lectura_actual", "consumo_kwh", "consumo_subsidio", "consumo_sin_subsidio"]),
]


def migrate_postgres() -> None:
    with engine.begin() as conn:
        for table, columns in POSTGRES_ALTERS:
            for column in columns:
                conn.execute(
                    text(
                        f"""
                        ALTER TABLE {table}
                        ALTER COLUMN {column} TYPE DOUBLE PRECISION
                        USING {column}::DOUBLE PRECISION
                        """
                    )
                )


def main() -> None:
    dialect = engine.dialect.name
    if dialect == "postgresql":
        migrate_postgres()
        print("Lecturas migradas a DOUBLE PRECISION correctamente.")
        return

    print(f"No se requiere migración para {dialect}. SQLite acepta decimales aunque la afinidad sea INTEGER.")


if __name__ == "__main__":
    main()
