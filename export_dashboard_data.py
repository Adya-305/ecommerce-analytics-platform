import os
import shutil
import duckdb

os.makedirs("dashboard/data", exist_ok=True)
con = duckdb.connect("data/olist.duckdb", read_only=True)

queries = {
    "fact_orders": """
        SELECT order_id, customer_unique_id, customer_state, order_status,
               CAST(order_purchase_timestamp AS DATE) AS purchase_date,
               CAST(order_delivered_customer_date AS DATE) AS delivered_date,
               CAST(order_estimated_delivery_date AS DATE) AS estimated_date,
               is_valid_delivered, delivery_days, days_vs_estimate,
               (days_vs_estimate > 0) AS is_late,
               n_items, items_revenue, freight_total, payment_total,
               main_payment_type, review_score, main_category
        FROM order_master
        WHERE order_purchase_timestamp >= '2017-01-01'
          AND order_purchase_timestamp <  '2018-09-01'
    """,
    "fact_order_items": """
        SELECT oi.order_id, oi.seller_id, pc.category,
               oi.price, oi.freight_value,
               CAST(o.order_purchase_timestamp AS DATE) AS purchase_date
        FROM order_items oi
        JOIN orders o ON oi.order_id = o.order_id
        JOIN products_clean pc ON oi.product_id = pc.product_id
        WHERE o.order_status = 'delivered'
          AND o.order_purchase_timestamp >= '2017-01-01'
          AND o.order_purchase_timestamp <  '2018-09-01'
    """,
    "cohort_retention": """
        WITH orders_c AS (
            SELECT customer_unique_id,
                   DATE_TRUNC('month', order_purchase_timestamp) AS order_month
            FROM order_master
            WHERE order_status = 'delivered'
              AND order_purchase_timestamp >= '2017-01-01'
              AND order_purchase_timestamp <  '2018-09-01'
        ),
        first_m AS (
            SELECT customer_unique_id, MIN(order_month) AS cohort_month
            FROM orders_c
            GROUP BY 1
        ),
        activity AS (
            SELECT DISTINCT f.cohort_month, o.customer_unique_id,
                   DATE_DIFF('month', f.cohort_month, o.order_month) AS month_offset
            FROM orders_c o
            JOIN first_m f ON o.customer_unique_id = f.customer_unique_id
        ),
        sizes AS (
            SELECT cohort_month, COUNT(*) AS cohort_size
            FROM first_m
            GROUP BY 1
        )
        SELECT CAST(a.cohort_month AS DATE) AS cohort_month, a.month_offset,
               COUNT(*) AS active_customers, s.cohort_size,
               ROUND(100.0 * COUNT(*) / s.cohort_size, 2) AS retention_pct
        FROM activity a
        JOIN sizes s ON a.cohort_month = s.cohort_month
        GROUP BY a.cohort_month, a.month_offset, s.cohort_size
        ORDER BY 1, 2
    """,
}

for name, q in queries.items():
    df = con.execute(q).df()
    df.to_csv(f"dashboard/data/{name}.csv", index=False)
    print(f"{name}: {len(df):,} rows")

con.close()
shutil.copy("data/processed/rfm_segments.csv", "dashboard/data/rfm_segments.csv")
print("rfm_segments copied")