-- Master table must have exactly one row per order
SELECT COUNT(*) AS n_rows, COUNT(DISTINCT order_id) AS unique_orders
FROM order_master;

-- Orders usable for delivery analysis
SELECT COUNT(*) AS valid_delivered_orders
FROM order_master
WHERE is_valid_delivered;

-- Valid delivered orders missing items or reviews
SELECT SUM(CASE WHEN n_items IS NULL THEN 1 ELSE 0 END) AS no_items,
       SUM(CASE WHEN review_score IS NULL THEN 1 ELSE 0 END) AS no_review
FROM order_master
WHERE is_valid_delivered;

-- Monthly order volume, to find sparse or partial months
SELECT DATE_TRUNC('month', order_purchase_timestamp) AS month,
       COUNT(*) AS orders
FROM order_master
GROUP BY 1
ORDER BY 1;
