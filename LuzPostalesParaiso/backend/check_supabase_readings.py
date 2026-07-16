from app.core.config import settings
from sqlalchemy import create_engine, text

print('DATABASE_URL=', settings.get_database_url())
engine = create_engine(settings.get_database_url(), pool_pre_ping=True)
with engine.connect() as conn:
    print('lecturas:', conn.execute(text('select count(*) from lecturas')).scalar())
    print('facturas:', conn.execute(text('select count(*) from facturas')).scalar())
    print('viviendas:', conn.execute(text('select count(*) from viviendas')).scalar())
    print('usuarios:', conn.execute(text('select count(*) from usuarios')).scalar())
    print('sample lecturas:')
    for row in conn.execute(text('select id, vivienda_id, ano, mes, lectura_actual, lectura_anterior from lecturas order by id desc limit 5')).all():
        print(row)
