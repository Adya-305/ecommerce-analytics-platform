"""Builds app/app.duckdb from the dashboard exports, without the original IDs."""
from pathlib import Path
import duckdb

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "dashboard" / "data"
DB = ROOT / "app" / "app.duckdb"

DB.unlink(missing_ok=True)
con = duckdb.connect(str(DB))

def csv(name):
    return f"read_csv_auto('{(DATA / name).as_posix()}')"

con.execute(f"CREATE TEMP TABLE o AS SELECT * FROM {csv('fact_orders.csv')}")
con.execute("""CREATE TEMP TABLE ids AS
    SELECT order_id, row_number() OVER (ORDER BY order_id) AS order_key FROM o""")
con.execute("""CREATE TABLE orders AS
    SELECT ids.order_key,
           dense_rank() OVER (ORDER BY o.customer_unique_id) AS customer_key,
           o.* EXCLUDE (order_id, customer_unique_id)
    FROM o JOIN ids USING (order_id)""")
con.execute(f"""CREATE TABLE order_items AS
    SELECT ids.order_key, i.category, i.price, i.freight_value
    FROM {csv('fact_order_items.csv')} i JOIN ids USING (order_id)""")

for table in ("orders", "order_items"):
    print(table, con.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0])
print("revenue check:", con.execute("""SELECT ROUND(SUM(items_revenue)) FROM orders
    WHERE order_status = 'delivered'
      AND purchase_date >= DATE '2017-01-01'
      AND purchase_date < DATE '2018-09-01'""").fetchone()[0])
con.close()
print("size MB:", round(DB.stat().st_size / 1e6, 1))
