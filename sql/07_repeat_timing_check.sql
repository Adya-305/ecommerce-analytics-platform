-- How soon after the first order is the second order placed,
-- and was it placed before the first order was delivered?
WITH seq AS (
    SELECT customer_unique_id, order_purchase_timestamp,
           order_delivered_customer_date,
           ROW_NUMBER() OVER (PARTITION BY customer_unique_id
                              ORDER BY order_purchase_timestamp) AS rn
    FROM order_master
    WHERE order_status = 'delivered'
),
pairs AS (
    SELECT a.customer_unique_id,
           DATE_DIFF('day', a.order_purchase_timestamp, b.order_purchase_timestamp) AS days_to_second,
           (b.order_purchase_timestamp < a.order_delivered_customer_date) AS second_before_first_delivered
    FROM seq a
    JOIN seq b ON a.customer_unique_id = b.customer_unique_id
              AND a.rn = 1 AND b.rn = 2
)
SELECT CASE WHEN days_to_second = 0 THEN '0 same day'
            WHEN days_to_second <= 7 THEN '1-7 days'
            WHEN days_to_second <= 30 THEN '8-30 days'
            WHEN days_to_second <= 90 THEN '31-90 days'
            WHEN days_to_second <= 180 THEN '91-180 days'
            ELSE '180+ days' END AS gap_bucket,
       COUNT(*) AS customers,
       SUM(CASE WHEN second_before_first_delivered THEN 1 ELSE 0 END) AS second_placed_before_first_delivered
FROM pairs
GROUP BY 1
ORDER BY MIN(days_to_second);