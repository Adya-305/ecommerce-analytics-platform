-- Payments: one row per order
CREATE OR REPLACE TABLE payments_agg AS
SELECT order_id,
       SUM(payment_value) AS payment_total,
       COUNT(*) AS n_payment_rows,
       MAX(payment_installments) AS max_installments,
       ARG_MAX(payment_type, payment_value) AS main_payment_type
FROM order_payments
GROUP BY order_id;

-- Reviews: one row per order, keeping the most recent review
CREATE OR REPLACE TABLE reviews_agg AS
SELECT order_id, review_score
FROM (
    SELECT order_id, review_score,
           ROW_NUMBER() OVER (
               PARTITION BY order_id
               ORDER BY review_creation_date DESC, review_answer_timestamp DESC
           ) AS rn
    FROM order_reviews
)
WHERE rn = 1;

-- Items: one row per order
CREATE OR REPLACE TABLE items_agg AS
SELECT order_id,
       COUNT(*) AS n_items,
       COUNT(DISTINCT seller_id) AS n_sellers,
       SUM(price) AS items_revenue,
       SUM(freight_value) AS freight_total
FROM order_items
GROUP BY order_id;

-- Products with English category names (unknown if missing)
CREATE OR REPLACE TABLE products_clean AS
SELECT p.product_id,
       COALESCE(t.product_category_name_english,
                p.product_category_name,
                'unknown') AS category
FROM products p
LEFT JOIN category_translation t
       ON p.product_category_name = t.product_category_name;

-- Main category of each order: the category of its highest-priced item
CREATE OR REPLACE TABLE order_category AS
SELECT order_id, category
FROM (
    SELECT oi.order_id, pc.category,
           ROW_NUMBER() OVER (
               PARTITION BY oi.order_id
               ORDER BY oi.price DESC, oi.order_item_id
           ) AS rn
    FROM order_items oi
    JOIN products_clean pc ON oi.product_id = pc.product_id
)
WHERE rn = 1;

-- Master table: exactly one row per order
CREATE OR REPLACE TABLE order_master AS
SELECT
    o.order_id,
    o.customer_id,
    c.customer_unique_id,
    c.customer_state,
    c.customer_city,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    (o.order_status = 'delivered'
     AND o.order_delivered_customer_date IS NOT NULL) AS is_valid_delivered,
    DATE_DIFF('day', o.order_purchase_timestamp,
              o.order_delivered_customer_date) AS delivery_days,
    DATE_DIFF('day', o.order_estimated_delivery_date,
              o.order_delivered_customer_date) AS days_vs_estimate,
    i.n_items,
    i.n_sellers,
    i.items_revenue,
    i.freight_total,
    p.payment_total,
    p.main_payment_type,
    p.max_installments,
    r.review_score,
    oc.category AS main_category
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
LEFT JOIN items_agg i ON o.order_id = i.order_id
LEFT JOIN payments_agg p ON o.order_id = p.order_id
LEFT JOIN reviews_agg r ON o.order_id = r.order_id
LEFT JOIN order_category oc ON o.order_id = oc.order_id;
