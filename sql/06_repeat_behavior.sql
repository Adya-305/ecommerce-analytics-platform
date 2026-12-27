-- 1. New versus returning customer orders by month
WITH ordered AS (
    SELECT customer_unique_id,
           DATE_TRUNC('month', order_purchase_timestamp) AS month,
           ROW_NUMBER() OVER (PARTITION BY customer_unique_id
                              ORDER BY order_purchase_timestamp) AS order_seq
    FROM order_master
    WHERE order_status = 'delivered'
)
SELECT month,
       COUNT(*) AS orders,
       SUM(CASE WHEN order_seq = 1 THEN 1 ELSE 0 END) AS new_customer_orders,
       SUM(CASE WHEN order_seq > 1 THEN 1 ELSE 0 END) AS returning_orders,
       ROUND(100.0 * SUM(CASE WHEN order_seq > 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS returning_pct
FROM ordered
WHERE month >= '2017-01-01' AND month < '2018-09-01'
GROUP BY 1
ORDER BY 1;

-- 2. How long until a customer's second order?
WITH seq AS (
    SELECT customer_unique_id, order_purchase_timestamp,
           ROW_NUMBER() OVER (PARTITION BY customer_unique_id
                              ORDER BY order_purchase_timestamp) AS rn
    FROM order_master
    WHERE order_status = 'delivered'
),
gaps AS (
    SELECT a.customer_unique_id,
           DATE_DIFF('day', a.order_purchase_timestamp, b.order_purchase_timestamp) AS days_to_second
    FROM seq a
    JOIN seq b ON a.customer_unique_id = b.customer_unique_id
              AND a.rn = 1 AND b.rn = 2
)
SELECT COUNT(*) AS customers_with_second_order,
       ROUND(AVG(days_to_second), 0) AS avg_days,
       MEDIAN(days_to_second) AS median_days,
       SUM(CASE WHEN days_to_second <= 30 THEN 1 ELSE 0 END) AS within_30d,
       SUM(CASE WHEN days_to_second <= 90 THEN 1 ELSE 0 END) AS within_90d,
       SUM(CASE WHEN days_to_second <= 180 THEN 1 ELSE 0 END) AS within_180d
FROM gaps;

-- 3. Repeat rate by prediction window (only customers with enough follow-up time)
WITH seq AS (
    SELECT customer_unique_id, order_purchase_timestamp,
           ROW_NUMBER() OVER (PARTITION BY customer_unique_id
                              ORDER BY order_purchase_timestamp) AS rn
    FROM order_master
    WHERE order_status = 'delivered'
),
firsts AS (
    SELECT customer_unique_id, order_purchase_timestamp AS first_ts FROM seq WHERE rn = 1
),
seconds AS (
    SELECT customer_unique_id, order_purchase_timestamp AS second_ts FROM seq WHERE rn = 2
)
SELECT 90 AS window_days,
       COUNT(*) AS eligible_customers,
       SUM(CASE WHEN s.second_ts IS NOT NULL
                 AND DATE_DIFF('day', f.first_ts, s.second_ts) <= 90 THEN 1 ELSE 0 END) AS repeaters,
       ROUND(100.0 * SUM(CASE WHEN s.second_ts IS NOT NULL
                 AND DATE_DIFF('day', f.first_ts, s.second_ts) <= 90 THEN 1 ELSE 0 END) / COUNT(*), 2) AS repeat_rate_pct
FROM firsts f
LEFT JOIN seconds s ON f.customer_unique_id = s.customer_unique_id
WHERE f.first_ts >= '2017-01-01' AND f.first_ts < '2018-06-01'
UNION ALL
SELECT 180 AS window_days,
       COUNT(*) AS eligible_customers,
       SUM(CASE WHEN s.second_ts IS NOT NULL
                 AND DATE_DIFF('day', f.first_ts, s.second_ts) <= 180 THEN 1 ELSE 0 END) AS repeaters,
       ROUND(100.0 * SUM(CASE WHEN s.second_ts IS NOT NULL
                 AND DATE_DIFF('day', f.first_ts, s.second_ts) <= 180 THEN 1 ELSE 0 END) / COUNT(*), 2) AS repeat_rate_pct
FROM firsts f
LEFT JOIN seconds s ON f.customer_unique_id = s.customer_unique_id
WHERE f.first_ts >= '2017-01-01' AND f.first_ts < '2018-03-01';