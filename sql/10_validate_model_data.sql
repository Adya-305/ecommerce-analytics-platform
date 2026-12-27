-- Must match query 08: 71,834 customers and 792 positives
SELECT COUNT(*) AS customers,
       SUM(repeat_90d) AS positives,
       SUM(CASE WHEN main_category IS NULL THEN 1 ELSE 0 END) AS null_category,
       SUM(CASE WHEN payment_total IS NULL THEN 1 ELSE 0 END) AS null_payment,
       SUM(CASE WHEN days_vs_estimate IS NULL THEN 1 ELSE 0 END) AS null_delay
FROM model_data;

-- Positives available in each part of the time-based split
SELECT CASE WHEN first_delivered_ts < '2018-01-01' THEN 'train (2017)'
            ELSE 'test (Jan-May 2018)' END AS split,
       COUNT(*) AS customers,
       SUM(repeat_90d) AS positives,
       ROUND(100.0 * SUM(repeat_90d) / COUNT(*), 2) AS positive_rate_pct
FROM model_data
GROUP BY 1
ORDER BY 1;