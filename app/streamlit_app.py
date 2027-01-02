from pathlib import Path
import duckdb
import streamlit as st

DB = Path(__file__).resolve().parent / "app.duckdb"

EXAMPLES = {
    "Monthly revenue": """SELECT date_trunc('month', purchase_date) AS month,
       ROUND(SUM(items_revenue)) AS revenue
FROM orders
WHERE order_status = 'delivered'
  AND purchase_date >= DATE '2017-01-01'
  AND purchase_date < DATE '2018-09-01'
GROUP BY 1 ORDER BY 1""",
    "Review score, late vs on time": """SELECT is_late, ROUND(AVG(review_score), 2) AS avg_review, COUNT(*) AS orders
FROM orders
WHERE is_valid_delivered AND review_score IS NOT NULL
GROUP BY 1 ORDER BY 1""",
}


def run_query(sql):
    """Runs one SELECT statement, read-only, with no access to other files."""
    con = duckdb.connect(str(DB), read_only=True,
                         config={"enable_external_access": False})
    try:
        statements = con.extract_statements(sql)
        if len(statements) != 1 or statements[0].type != duckdb.StatementType.SELECT:
            raise ValueError("Only a single SELECT query is allowed.")
        return con.execute(sql).fetchmany(1000), [c[0] for c in con.description]
    finally:
        con.close()


st.title("Olist e-commerce explorer")
st.caption("Public Olist data. Revenue = item prices on delivered orders, in R$.")

choice = st.selectbox("Example", list(EXAMPLES))
sql = st.text_area("SQL", EXAMPLES[choice], height=220)

if st.button("Run"):
    try:
        rows, columns = run_query(sql)
        st.dataframe([dict(zip(columns, r)) for r in rows])
    except Exception as e:
        st.error(str(e))
