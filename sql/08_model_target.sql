-- Modeling population and positive rate for the revised target
WITH seq AS (
    SELECT customer_unique_id, order_id, order_purchase_timestamp,
           order_delivered_customer_date,
           ROW_NUMBER() OVER (PARTITION BY customer_unique_id
                              ORDER BY order_purchase_timestamp, order_id) AS rn
    FROM order_master
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
),
firsts AS (
    SELECT customer_unique_id,
           order_delivered_customer_date AS first_delivered_ts
    FROM seq
    WHERE rn = 1
),
flags AS (
    SELECT f.customer_unique_id,
           MAX(CASE WHEN s.rn > 1
                     AND s.order_purchase_timestamp <= f.first_delivered_ts
                    THEN 1 ELSE 0 END) AS reordered_before_delivery,
           MAX(CASE WHEN s.rn > 1
                     AND s.order_purchase_timestamp > f.first_delivered_ts
                     AND s.order_purchase_timestamp <= f.first_delivered_ts + INTERVAL 90 DAY
                    THEN 1 ELSE 0 END) AS repeat_90d
    FROM firsts f
    JOIN seq s ON f.customer_unique_id = s.customer_unique_id
    WHERE f.first_delivered_ts >= '2017-01-01'
      AND f.first_delivered_ts < '2018-06-01'
    GROUP BY f.customer_unique_id
)
SELECT COUNT(*) AS all_customers,
       SUM(reordered_before_delivery) AS excluded_reordered_before_delivery,
       SUM(CASE WHEN reordered_before_delivery = 0 THEN 1 ELSE 0 END) AS modeling_population,
       SUM(CASE WHEN reordered_before_delivery = 0 AND repeat_90d = 1 THEN 1 ELSE 0 END) AS positives,
       ROUND(100.0 * SUM(CASE WHEN reordered_before_delivery = 0 AND repeat_90d = 1 THEN 1 ELSE 0 END)
             / SUM(CASE WHEN reordered_before_delivery = 0 THEN 1 ELSE 0 END), 2) AS positive_rate_pct
FROM flags;