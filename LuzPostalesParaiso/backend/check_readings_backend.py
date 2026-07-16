import sqlite3
from pathlib import Path

backend_dir = Path(__file__).resolve().parent
db_path = backend_dir / 'portales_facturacion.db'
print('DB path:', db_path)
conn = sqlite3.connect(db_path)
cur = conn.cursor()
cur.execute("SELECT id, vivienda_id, ano, mes, lectura_actual, lectura_anterior, offline_id FROM lecturas ORDER BY id DESC LIMIT 10")
rows = cur.fetchall()
print('latest lecturas:', rows)
cur.execute('SELECT count(*) FROM lecturas')
print('total lecturas:', cur.fetchone()[0])
cur.execute('SELECT count(*) FROM facturas')
print('total facturas:', cur.fetchone()[0])
cur.execute('SELECT count(*) FROM viviendas')
print('total viviendas:', cur.fetchone()[0])
conn.close()
