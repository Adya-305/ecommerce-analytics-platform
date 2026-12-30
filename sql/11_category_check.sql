SELECT pc.category, ROUND(SUM(oi.price), 0) AS revenue
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id
JOIN products_clean pc ON oi.product_id = pc.product_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp < '2018-09-01'
GROUP BY 1
ORDER BY 2 DESC
LIMIT 12;