import sys
import duckdb

con = duckdb.connect("data/olist.duckdb")
sql = open(sys.argv[1], encoding="utf-8").read()

for q in sql.split(";"):
    lines = [l for l in q.splitlines() if not l.strip().startswith("--")]
    stmt = "\n".join(lines).strip()
    if stmt:
        con.execute(stmt)

con.close()
print("Tables built successfully.")