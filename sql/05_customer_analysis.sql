-- 1. How many customers buy more than once?
WITH cust AS (
    SELECT customer_unique_id, COUNT(*) AS n_orders
    FROM order_master
    WHERE order_status = 'delivered'
      AND order_purchase_timestamp >= '2017-01-01'
      AND order_purchase_timestamp < '2018-09-01'
    GROUP BY 1
)
SELECT COUNT(*) AS customers,
       SUM(CASE WHEN n_orders > 1 THEN 1 ELSE 0 END) AS repeat_customers,
       ROUND(100.0 * SUM(CASE WHEN n_orders > 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS repeat_rate_pct,
       MAX(n_orders) AS max_orders
FROM cust;

-- 2. Distribution of orders per customer
WITH cust AS (
    SELECT customer_unique_id, COUNT(*) AS n_orders
    FROM order_master
    WHERE order_status = 'delivered'
      AND order_purchase_timestamp >= '2017-01-01'
      AND order_purchase_timestamp < '2018-09-01'
    GROUP BY 1
)
SELECT n_orders, COUNT(*) AS customers
FROM cust
GROUP BY 1
ORDER BY 1;

-- 3. Average retention by months since first purchase (cohorts Jan 2017 - Feb 2018)
WITH orders_c AS (
    SELECT customer_unique_id,
           DATE_TRUNC('month', order_purchase_timestamp) AS order_month
    FROM order_master
    WHERE order_status = 'delivered'
      AND order_purchase_timestamp >= '2017-01-01'
      AND order_purchase_timestamp < '2018-09-01'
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
eligible AS (
    SELECT COUNT(*) AS cohort_total
    FROM first_m
    WHERE cohort_month <= '2018-02-01'
)
SELECT a.month_offset,
       COUNT(*) AS returning_customers,
       e.cohort_total,
       ROUND(100.0 * COUNT(*) / e.cohort_total, 2) AS retention_pct
FROM activity a
CROSS JOIN eligible e
WHERE a.month_offset BETWEEN 1 AND 6
  AND a.cohort_month <= '2018-02-01'
GROUP BY a.month_offset, e.cohort_total
ORDER BY a.month_offset;
