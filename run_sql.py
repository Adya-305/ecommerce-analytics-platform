import sys
import duckdb

con = duckdb.connect("data/olist.duckdb", read_only=True)
sql = open(sys.argv[1], encoding="utf-8").read()

queries = [q for q in sql.split(";") if q.strip()]
for i, q in enumerate(queries, 1):
    print(f"\n--- Query {i} ---")
    print(con.execute(q).df().to_string(index=False))