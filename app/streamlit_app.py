from pathlib import Path
import duckdb
import streamlit as st
from google import genai

DB = Path(__file__).resolve().parent / "app.duckdb"
MODEL = "gemini-3.8-flash"

PROMPT = """You write one DuckDB SELECT query that answers the question.
Return only the SQL, with no explanation and no markdown.

Tables:
orders(order_key, customer_key, customer_state, order_status, purchase_date,
  delivered_date, estimated_date, is_valid_delivered, delivery_days,
  days_vs_estimate, is_late, n_items, items_revenue, freight_total,
  payment_total, main_payment_type, review_score, main_category)
order_items(order_key, category, price, freight_value)

Rules:
- When ranking or comparing, also return the number used, with a clear column name.
- Revenue is SUM(items_revenue), or SUM(order_items.price) by category,
  with order_status = 'delivered'.
- Unless the question gives dates, use purchase_date >= DATE '2017-01-01'
  and purchase_date < DATE '2018-09-01'.
- A customer is customer_key. customer_state is a two-letter Brazilian code.
- For delivery and review questions, filter is_valid_delivered.
- Category names are English with underscores, such as health_beauty.

Question: """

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


def write_sql(question):
    client = genai.Client(api_key=st.secrets["GEMINI_API_KEY"])
    reply = client.models.generate_content(model=MODEL, contents=PROMPT + question)
    return reply.text.strip().removeprefix("```sql").strip("`").strip()


def use_example():
    st.session_state.sql = EXAMPLES[st.session_state.example]


st.title("Olist e-commerce explorer")
st.caption("Public Olist data. Revenue = item prices on delivered orders, in R$.")

st.selectbox("Example", list(EXAMPLES), key="example", on_change=use_example)
if "sql" not in st.session_state:
    use_example()

question = st.text_input("Or ask in plain English", max_chars=300,
                         placeholder="Which 5 categories earned the most?")
if st.button("Write SQL") and question:
    try:
        with st.spinner("Writing SQL..."):
            st.session_state.sql = write_sql(question)
    except Exception as e:
        st.error(f"Could not write SQL: {e}")

st.text_area("SQL (check it before running)", key="sql", height=220)

if st.button("Run"):
    try:
        rows, columns = run_query(st.session_state.sql)
        st.dataframe([dict(zip(columns, r)) for r in rows])
    except Exception as e:
        st.error(str(e))