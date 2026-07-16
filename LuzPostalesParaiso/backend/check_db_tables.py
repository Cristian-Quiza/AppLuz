import sqlite3
import os

# db path relative al repo root
repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
db_path = os.path.join(repo_root, "portales_facturacion.db")
print("DB path:", db_path)
conn = sqlite3.connect(db_path)
tables = [r[0] for r in conn.execute("SELECT name FROM sqlite_master WHERE type='table';")]
print("Tables:", tables)
conn.close()
