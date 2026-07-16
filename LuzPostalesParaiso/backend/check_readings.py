import sqlite3
from pathlib import Path

repo_root = Path(__file__).resolve().parent.parent
db_path = repo_root / 'portales_facturacion.db'
print('DB path:', db_path)
conn = sqlite3.connect(db_path)
cur = conn.cursor()
cur.execute("SELECT id, vivienda_id, ano, mes, lectura_actual, lectura_anterior, offline_id FROM lecturas WHERE offline_id='test-alumbrado'")
rows = cur.fetchall()
print('test rows:', rows)
cur.execute('SELECT count(*) FROM lecturas WHERE ano=? AND mes=?', (2026, 6))
print('current period count:', cur.fetchone()[0])
cur.execute('SELECT count(*) FROM lecturas')
print('total lecturas:', cur.fetchone()[0])
cur.execute('SELECT count(*) FROM facturas')
print('total facturas:', cur.fetchone()[0])
cur.execute('SELECT count(*) FROM viviendas')
print('total viviendas:', cur.fetchone()[0])
cur.execute('SELECT id, vivienda_id, ano, mes, total FROM facturas ORDER BY id DESC LIMIT 5')
print('últimas facturas:', cur.fetchall())
conn.close()
