-- 1. Monthly KPIs with month-over-month revenue growth (LAG window function)
WITH monthly AS (
    SELECT DATE_TRUNC('month', order_purchase_timestamp) AS month,
           COUNT(*) AS orders,
           ROUND(SUM(items_revenue), 0) AS revenue,
           ROUND(SUM(items_revenue) / COUNT(*), 2) AS avg_order_value
    FROM order_master
    WHERE order_status = 'delivered'
      AND order_purchase_timestamp >= '2017-01-01'
      AND order_purchase_timestamp < '2018-09-01'
    GROUP BY 1
)
SELECT month, orders, revenue, avg_order_value,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY month))
             / LAG(revenue) OVER (ORDER BY month), 1) AS revenue_mom_pct
FROM monthly
ORDER BY month;

-- 2. Top 10 categories by revenue with share and cumulative share
WITH cat AS (
    SELECT pc.category,
           COUNT(DISTINCT oi.order_id) AS orders,
           ROUND(SUM(oi.price), 0) AS revenue
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    JOIN products_clean pc ON oi.product_id = pc.product_id
    WHERE o.order_status = 'delivered'
    GROUP BY 1
)
SELECT RANK() OVER (ORDER BY revenue DESC) AS rnk,
       category, orders, revenue,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 1) AS pct_of_revenue,
       ROUND(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC)
             / SUM(revenue) OVER (), 1) AS cumulative_pct
FROM cat
ORDER BY revenue DESC
LIMIT 10;

-- 3. Top 10 states by revenue
SELECT customer_state,
       COUNT(*) AS orders,
       ROUND(SUM(items_revenue), 0) AS revenue,
       ROUND(100.0 * SUM(items_revenue) / SUM(SUM(items_revenue)) OVER (), 1) AS pct_of_revenue
FROM order_master
WHERE order_status = 'delivered'
GROUP BY 1
ORDER BY revenue DESC
LIMIT 10;

-- 4. Top 10 sellers by revenue with share of total
WITH seller_rev AS (
    SELECT oi.seller_id,
           COUNT(DISTINCT oi.order_id) AS orders,
           ROUND(SUM(oi.price), 0) AS revenue
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY 1
)
SELECT RANK() OVER (ORDER BY revenue DESC) AS rnk,
       seller_id, orders, revenue,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 1) AS pct_of_revenue
FROM seller_rev
ORDER BY revenue DESC
LIMIT 10;
