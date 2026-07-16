import os
from typing import Any

from sqlalchemy import MetaData, Table, create_engine, text
from sqlalchemy.exc import SQLAlchemyError

from app.db.database import Base


TABLE_ORDER = [
    "usuarios",
    "manzanas",
    "viviendas",
    "tarifas",
    "lecturas",
    "facturas",
    "pagos",
    "configuraciones",
]


def load_required_env(var_name: str) -> str:
    value = os.getenv(var_name, "").strip()
    if not value:
        raise RuntimeError(f"Falta variable de entorno requerida: {var_name}")
    return value


def get_source_engine():
    sqlite_path = os.getenv("SQLITE_PATH", "./portales_facturacion.db")
    return create_engine(f"sqlite:///{sqlite_path}")


def get_target_engine():
    database_url = load_required_env("DATABASE_URL")
    if not database_url.startswith("postgresql://"):
        raise RuntimeError("DATABASE_URL debe iniciar con 'postgresql://'")
    return create_engine(database_url, pool_pre_ping=True)


def clean_row(row: dict[str, Any], target_columns: set[str]) -> dict[str, Any]:
    return {k: v for k, v in row.items() if k in target_columns}


def copy_table(source_conn, target_conn, table_name: str) -> int:
    source_table = Table(table_name, MetaData(), autoload_with=source_conn)
    target_table = Table(table_name, MetaData(), autoload_with=target_conn)

    source_rows = source_conn.execute(source_table.select()).mappings().all()
    if not source_rows:
        return 0

    target_columns = {col.name for col in target_table.columns}
    payload = [clean_row(dict(row), target_columns) for row in source_rows]

    target_conn.execute(target_table.insert(), payload)
    return len(payload)


def reset_sequence(target_conn, table_name: str):
    sql = f"""
    SELECT setval(
        pg_get_serial_sequence('public.{table_name}', 'id'),
        COALESCE((SELECT MAX(id) FROM public.{table_name}), 1),
        true
    )
    """
    target_conn.execute(text(sql))


def truncate_target_tables(target_conn):
    joined_tables = ", ".join(f"public.{name}" for name in reversed(TABLE_ORDER))
    target_conn.execute(
        text(
            f"TRUNCATE TABLE {joined_tables} RESTART IDENTITY CASCADE"
        )
    )


def main():
    source_engine = get_source_engine()
    target_engine = get_target_engine()

    print("Creando estructura en Postgres...")
    Base.metadata.create_all(bind=target_engine)

    print("Copiando datos...")
    total_inserted = 0
    with source_engine.connect() as source_conn, target_engine.begin() as target_conn:
        truncate_target_tables(target_conn)

        for table_name in TABLE_ORDER:
            inserted = copy_table(source_conn, target_conn, table_name)
            total_inserted += inserted
            print(f" - {table_name}: {inserted} filas")

        print("Ajustando secuencias...")
        for table_name in TABLE_ORDER:
            reset_sequence(target_conn, table_name)

    print(f"Migracion finalizada. Filas copiadas: {total_inserted}")


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, SQLAlchemyError) as exc:
        print(f"Error de migracion: {exc}")
        raise SystemExit(1)
