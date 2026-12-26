-- 1. Are order IDs unique in the orders table?
SELECT COUNT(*) AS n_rows, COUNT(DISTINCT order_id) AS unique_orders
FROM orders;

-- 2. customer_id versus real people (customer_unique_id)
SELECT COUNT(DISTINCT customer_id) AS customer_ids,
       COUNT(DISTINCT customer_unique_id) AS real_people
FROM customers;

-- 3. Order status breakdown
SELECT order_status,
       COUNT(*) AS n,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM orders
GROUP BY 1
ORDER BY 2 DESC;

-- 4. Missing timestamps in orders
SELECT COUNT(*) - COUNT(order_approved_at) AS missing_approved,
       COUNT(*) - COUNT(order_delivered_carrier_date) AS missing_carrier_date,
       COUNT(*) - COUNT(order_delivered_customer_date) AS missing_delivery_date
FROM orders;

-- 5. Delivered orders that have no delivery date (inconsistent)
SELECT COUNT(*) AS delivered_without_date
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NULL;

-- 6. Date range of the data
SELECT MIN(order_purchase_timestamp) AS first_order,
       MAX(order_purchase_timestamp) AS last_order
FROM orders;

-- 7. Orders with more than one review
SELECT COUNT(*) AS orders_with_multiple_reviews
FROM (SELECT order_id FROM order_reviews GROUP BY order_id HAVING COUNT(*) > 1);

-- 8. Orders with more than one payment row
SELECT COUNT(*) AS orders_with_multiple_payments
FROM (SELECT order_id FROM order_payments GROUP BY order_id HAVING COUNT(*) > 1);

-- 9. Products with no category
SELECT COUNT(*) AS products_missing_category
FROM products
WHERE product_category_name IS NULL;

-- 10. Impossible prices or freight values
SELECT COUNT(*) AS bad_price_rows
FROM order_items
WHERE price <= 0 OR freight_value < 0;