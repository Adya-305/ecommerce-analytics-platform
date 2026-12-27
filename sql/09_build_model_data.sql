-- One row per customer: features from the first order, target from later orders
CREATE OR REPLACE TABLE model_data AS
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
    SELECT customer_unique_id, order_id AS first_order_id,
           order_delivered_customer_date AS first_delivered_ts
    FROM seq
    WHERE rn = 1
      AND order_delivered_customer_date >= '2017-01-01'
      AND order_delivered_customer_date < '2018-06-01'
),
flags AS (
    SELECT f.customer_unique_id, f.first_order_id, f.first_delivered_ts,
           MAX(CASE WHEN s.rn > 1
                     AND s.order_purchase_timestamp <= f.first_delivered_ts
                    THEN 1 ELSE 0 END) AS reordered_before_delivery,
           MAX(CASE WHEN s.rn > 1
                     AND s.order_purchase_timestamp > f.first_delivered_ts
                     AND s.order_purchase_timestamp <= f.first_delivered_ts + INTERVAL 90 DAY
                    THEN 1 ELSE 0 END) AS repeat_90d
    FROM firsts f
    JOIN seq s ON f.customer_unique_id = s.customer_unique_id
    GROUP BY f.customer_unique_id, f.first_order_id, f.first_delivered_ts
)
SELECT fl.customer_unique_id, fl.first_order_id, fl.first_delivered_ts, fl.repeat_90d,
       om.customer_state, om.main_category, om.n_items, om.n_sellers,
       om.items_revenue, om.freight_total, om.payment_total,
       om.main_payment_type, om.max_installments,
       om.delivery_days, om.days_vs_estimate,
       DAYOFWEEK(om.order_purchase_timestamp) AS purchase_dow
FROM flags fl
JOIN order_master om ON fl.first_order_id = om.order_id
WHERE fl.reordered_before_delivery = 0;