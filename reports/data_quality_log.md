# Data Quality Log

Dataset: Olist Brazilian E-Commerce (9 tables, 99,441 orders, Sep 2016 - Oct 2018).
All money values are in Brazilian reais (R$).

## 1. Metric definitions and scope

| Item | Definition |
|------|------------|
| Revenue | Sum of item prices (excluding freight) on delivered orders |
| Order | One order_id. Delivered status only unless stated |
| Customer | One customer_unique_id (not customer_id) |
| Analysis window | Jan 2017 - Aug 2018 (other months have too little data) |
| Repeat purchase | A new order placed after the first order's delivery date and within 90 days of it |

## 2. Data quality checks

| # | Area | Check | Finding | Decision |
|---|------|-------|---------|----------|
| 1 | Orders | Duplicate order IDs | 99,441 rows and 99,441 unique order IDs | No action |
| 2 | Customers | customer_id vs real people | 99,441 customer IDs map to 96,096 unique customer_unique_id values | Use customer_unique_id for retention, RFM and repeat analysis |
| 3 | Orders | Status mix | 96,478 delivered (97.02%). 2,963 others (2.98%): shipped 1,107, canceled 625, unavailable 609, invoiced 314, processing 301, created 5, approved 2 | Use delivered orders only for revenue, delivery and review analysis |
| 4 | Orders | Missing timestamps | 160 missing approval, 1,783 missing carrier date, 2,965 missing delivery date | Keep the orders, exclude them from delivery analysis |
| 5 | Orders | Delivered but no delivery date | 8 orders | Exclude from delivery-time analysis (96,470 valid delivered orders remain) |
| 6 | Coverage | Date range and sparse months | 2016-09-04 to 2018-10-17. Sep-Dec 2016 has 329 orders in total and Nov 2016 is missing. Sep-Oct 2018 has 20 orders (data cutoff) | Restrict trend, KPI and forecast work to Jan 2017 - Aug 2018 |
| 7 | Reviews | Orders with multiple reviews | 547 orders | Keep the most recent review per order |
| 8 | Reviews | Missing reviews | 646 valid delivered orders (0.7%) | Keep for revenue analysis, exclude from review analysis |
| 9 | Payments | Orders with multiple payment rows | 2,961 orders | Aggregate payments to one row per order before joining |
| 10 | Products | Missing category | 610 products | Label as 'unknown' and keep |
| 11 | Order items | Invalid price or freight | 0 rows with price <= 0 or negative freight | No action |
| 12 | Master table | Validation of order_master | 99,441 rows, 99,441 unique orders, and every valid delivered order has items | Use order_master for all later analysis |
| 13 | Seasonality | November 2017 spike | 7,544 orders placed (7,289 delivered), coinciding with Black Friday | Keep as a genuine event and make the forecast seasonality-aware |
| 14 | Repeat orders | Timing of second orders | Of 2,801 customers with a second order, 829 ordered on the same day as the first, and 1,063 (including those 829) ordered before the first order was delivered | Define a repeat as an order placed after first delivery. Exclude customers who reordered before first delivery from modeling |

## 3. Cleaning actions (derived tables built in sql/02)

| Table | What it does |
|-------|--------------|
| payments_agg | One row per order: total payment, number of payment rows, main payment type, max installments |
| reviews_agg | One row per order, keeping the latest review score |
| items_agg | One row per order: item count, seller count, item revenue, freight |
| products_clean | English category names, 'unknown' when missing |
| order_category | Main category of each order (its highest-priced item) |
| order_master | One row per order with all of the above, delivery days, days versus estimate, and a valid-delivered flag |

## 4. Key insights

Scope for insights 1-6: delivered orders, Jan 2017 - Aug 2018.

1. **Growth has plateaued.** Jan-Aug 2018 revenue (about R$7.2M) was about 2.4x the same months of 2017 (about R$3.0M), but monthly revenue has been flat at R$0.83-0.98M since Jan 2018.
   -> Growth is no longer coming from new volume, so investigate acquisition and retention.
2. **Growth was volume-driven.** Average order value stayed between R$124 and R$149 throughout.
   -> Test basket-size levers such as bundles and free-shipping thresholds.
3. **Black Friday drives a major spike.** Nov 2017 had 7,289 delivered orders (+52.4% revenue month-over-month), then revenue fell 26.5% in December.
   -> Plan inventory and logistics for November, and make the forecast model seasonality-aware.
4. **Category mix is diversified.** The top 5 categories make up 39.8% of revenue and the top 10 make up 62.4%.
   -> Treat high-ticket and high-volume categories differently in promotions.
5. **Revenue is geographically concentrated.** SP, RJ and MG account for 63.3% of revenue, and the top 10 states for 87.6%.
   -> Prioritize marketing and logistics there, and check delivery performance elsewhere.
6. **The seller base is not concentrated.** The top 10 sellers produce about 13% of revenue, and the largest produces 1.7%.
   -> Low dependency risk on any single seller.
7. **Customers rarely buy a second time.** Of 93,104 customers (Jan 2017 - Aug 2018), 90,315 (97.0%) bought once and 2,789 (3.0%) bought again. The most orders by one customer was 15. This is the headline figure. Insight 11 shows how many of those second orders are genuine returns.
   -> The business depends on continuous acquisition, so retention is the largest untapped lever.
8. **Cohort retention is very low.** For customers whose first purchase was Jan 2017 - Feb 2018 (n = 55,267), month-1 retention is 0.48%, falling to about 0.23% by month 6. Each month counts customers who bought in that calendar month, so the figures are not cumulative.
   -> Post-purchase engagement (reminders, loyalty offers) is worth testing, especially in the first months.
9. **Modeling implications.** With about 3% repeat customers, standard RFM frequency scoring is degenerate and the repeat target is highly imbalanced.
   -> Use a modified RFM (frequency bands 1 / 2 / 3+) and evaluate the repeat model with PR-AUC and lift, not accuracy.
10. **The growth plateau is a new-customer story.** 96-97% of every month's orders come from first-time customers. New-customer orders have been flat to slightly down since Jan 2018 (about 5,900-6,800 per month), while the returning-customer share stayed at 3-4%.
    -> Acquisition-led growth has stalled and loyalty never improved, so retention is the main untapped lever.
11. **Many "repeat" orders are not real returns.** Of 2,801 customers with a second order, 829 (30%) placed it on the same day as the first and 1,063 (38%) placed it before the first order was delivered. Only 1,738 customers ordered again after receiving their first order.
    -> Headline repeat rates overstate loyalty, so a repeat is defined as an order placed after first delivery.
12. **Genuine returns are spread over many months.** Of the 1,738 post-delivery returners, about 21% ordered within 30 days of their first purchase, 28% in 31-90 days, 24% in 91-180 days and 28% after 180 days (recent customers are right-censored, so late returns are understated).
    -> There is no single quick-return window, so retention campaigns should run across the first several months.
13. **Model target (revised).** Repeat purchase = a new order placed after the first order's delivery date and within 90 days of it. Customers who reordered before first delivery are excluded from the modeling population. First deliveries from Jan 2017 to May 2018 are eligible so every customer has a full 90-day follow-up.
    -> Prevents data leakage from delivery-experience features.
14. **Model population and class balance.** 72,782 customers had a first delivery between Jan 2017 and May 2018. 948 (1.3%) reordered before their first delivery and are excluded, leaving 71,834 customers. Of these, 792 (1.10%) placed another order within 90 days after delivery, roughly 90 non-repeaters per repeater.
    -> Expect a modest model. Evaluate with PR-AUC (random baseline = 1.1%) and lift, use a time-based split, and report uncertainty.
15. **Late delivery strongly lowers review scores.** Of 95,560 reviewed delivered orders (Jan 2017 - Aug 2018), 6.7% arrived after the promised date. Late orders average 2.27 stars (median 1) versus 4.29 (median 5) for on-time orders. Mann-Whitney U: p < 0.001, effect size 0.82 (an on-time order outscores a late one 82% of the time).
    -> Keeping the promised delivery date is a major satisfaction lever. Association only: seller, region and product effects were not controlled for.
16. **The penalty grows with the delay and is asymmetric.** Average review: 4.19 on time, 3.29 for 1-3 days late, 2.10 for 4-7 days late, 1.70 for 8+ days late. Arriving 8+ days early scores 4.32, only 0.13 above on time.
    -> Reliability of the promise matters more than speed. Flag orders at risk of missing their date and contact the customer early.
17. **Delivery estimates look conservative.** 74% of delivered orders arrive 8 or more days before the estimated date.
    -> "Late" means late against a padded promise, which makes the misses more serious.
19. **Revenue is concentrated in high-spend one-time buyers.** Using a modified RFM (Frequency bands 1 / 2 / 3+, Recency and Monetary in quintiles), one-time customers in the top 40% by spend are 37.7% of customers but 71.3% of revenue (average spend R$267 vs R$55 for other one-time customers).
    -> Marketing effort should be weighted by customer value, not spread evenly.
20. **Largest reactivation pool.** 20,680 high-value one-time customers (22.2% of customers, 42.0% of historical revenue, last order about 11 months ago on average). Illustratively, each 1% reactivated is about 207 customers or R$55K at their past average spend. Realistic rates are likely low, since only 1.1% of customers reorder within 90 days of delivery.
    -> Run a win-back test with a holdout group and measure incremental revenue.
21. **Repeat customers are rare and not unusually valuable per head.** 2,789 repeaters (3.0% of customers) generate 5.5% of revenue. Average lifetime spend is about R$260, roughly 1.8x the average customer but equal to one high-value one-time order.
    -> A large first basket is worth about as much as repeat behavior, so first-order quality matters.
22. **Monetary value is heavily right-skewed.** Median R$89.7, mean R$141.6, maximum R$13,440.
    -> Log-transform before clustering, and keep the outliers (they are real orders).
19. **Spend is concentrated in one-time buyers.** Using a modified RFM (Frequency = distinct purchase days in bands 1 / 2 / 3+, Recency and Monetary in quintiles), one-time customers spending above about R$110 are 35,671 customers (38.3%) but 72.5% of revenue. Their average spend is about R$268 versus about R$56 for other one-time customers.
    -> Marketing effort should be weighted by customer value, not spread evenly.
20. **Largest reactivation pool.** 21,140 high-value one-time customers (22.7% of customers, 43.0% of historical revenue, last order about 11 months ago on average). Illustratively, each 1% reactivated is about 211 customers or R$57K at their past average spend of R$268. Realistic rates are likely low, since only about 1.1% of first-time customers reorder within 90 days of delivery.
    -> Run a win-back test with a holdout group and measure incremental revenue.
21. **True repeat customers are rare and not much more valuable than a large first order.** 2,005 customers (2.2%) bought on 2+ distinct days and generate about 4.1% of historical revenue. Their average lifetime spend is R$271.5, about 1.9x the average customer (R$141.6) and about equal to one high-value one-time customer (R$268).
    -> First-order quality matters about as much as repeat behavior. Revenue shares are historical spend, not future value.
25. **No strong natural clusters.** K-Means on recency, log-spend and a repeat flag gives silhouette scores of only 0.34-0.36 for k = 3 to 8, with the elbow at k = 4. Customers form a continuum rather than distinct groups.
    -> Use the rule-based RFM segments for business action and treat K-Means as a cross-check.
26. **K-Means agrees with RFM on value concentration.** At k = 4 the largest cluster (34.7% of customers) holds 62.4% of revenue, and the repeat-customer cluster is exactly the 2,005 repeaters. The k = 2 silhouette of 0.757 only reflects the binary repeat feature and is not evidence of clustering quality.
    -> Report K-Means as supporting evidence, not as a separate segmentation.
27. **K-Means and rule-based segments agree on structure and differ on recency.** Both repeat segments fall 100% in the repeat cluster and "New high-value" falls 100% in the higher-spender cluster. K-Means splits the 21,140 high-value inactive customers into 43% long-lapsed (last order over a year ago) and 57% higher-spend and somewhat more recent.
    -> Test win-back offers on the more recent half first.
28. **Model dataset validated.** The model table has 71,834 customers and 792 positives (1.10%), matching the independent SQL count, with no missing values in the features. Time-based split: train = first delivery in 2017 (39,124 customers, 448 positives, 1.15%), test = Jan-May 2018 (32,710 customers, 344 positives, 1.05%).
    -> Test metrics rest on 344 positives, so report bootstrap confidence intervals. Training labels for late-2017 customers look into early 2018, so the train and test periods overlap slightly in calendar time (state as a limitation).
29. **The repeat-purchase model beats random only slightly.** On the Jan-May 2018 test period (32,710 customers, 344 repeaters), logistic regression reached PR-AUC 0.0131 (random = 0.0105), ROC-AUC 0.556 and a top-decile lift of 1.51 (95% bootstrap CI 1.18-1.92), capturing about 52 of 344 repeaters in the top 10% versus about 34 expected by chance. Random forest (lift 1.42, CI 1.08-1.80) and XGBoost (lift 1.25, CI 0.92-1.59) were statistically indistinguishable from logistic regression, and XGBoost's interval includes 1.0.
    -> First-order attributes carry only a weak signal about who returns. Logistic regression is kept as the simplest model within noise. Hyperparameters were fixed in advance and never tuned on the test set.
30. **Features exclude the review score on purpose.** Review scores can be written after the second purchase and would leak the future. Features are limited to what is known at first delivery (order value, freight, payment, category, state, delivery speed and lateness).
    -> A "with review score" variant should be reported separately and flagged as leakage-prone.
31. **The model score separates the extremes but not the middle.** On the test period, the top score decile repeats at 1.59% (52 of 3,271) against a 1.05% average, deciles 1-2 together at 1.42% (93 of 6,542) and deciles 9-10 at 0.69% (45 of 6,542). The middle deciles fluctuate between 0.92% and 1.22% with no clean staircase. With about 34 repeaters per decile, one decile's rate has a standard error of about 0.18 percentage points.
    -> Use the score to broadly deprioritize the bottom 20% and prioritize the top 10%, not for fine-grained ranking.
32. **Delivery speed drives the model's small edge.** Permutation importance (drop in PR-AUC when a feature is shuffled): delivery_days 0.0023, main_category 0.0012, freight_ratio 0.0006. Everything else is within noise or negative. Shuffling delivery_days removes roughly 90% of the model's 0.0026 PR-AUC advantage over random. The importance std reflects shuffle randomness only, not test-sample uncertainty.
    -> Delivery speed is the first lever to investigate. Do not select features on test-period importance.
33. **A late first delivery is associated with fewer repeat purchases.** 90-day repeat rate: 1.13% (756 of 66,701) for on-time or early first deliveries, versus 0.65% (18 of 2,762) for 1-7 days late and 0.76% (18 of 2,371) for 8+ days late. All late customers combined: 0.70% (36 of 5,133). Odds ratio 0.62, Fisher exact p = 0.0035. The test was planned in advance.
    -> Association only, with just 36 repeaters in the late group and no adjustment for state, seller or category. If the whole gap were causal it would amount to about 22 repeaters among 71,834 customers. Lateness hits reviews far harder (6.8x more 1-2 star reviews) than repeat purchasing (38% lower odds).
34. **Slower first deliveries are followed by fewer repeat purchases.** 90-day repeat rate by days from purchase to delivery of the first order: 0-7 days 1.38% (276 of 19,996), 8-14 days 1.10% (318 of 28,896), 15-21 days 0.89% (117 of 13,141), 22-30 days 0.93% (57 of 6,137), 31+ days 0.66% (24 of 3,664). The 0-7 day and 31+ day ranges (1.23-1.55% and 0.44-0.97%) do not overlap, while the 15-21 and 22-30 day buckets are statistically tied. Only 5,133 customers were late against their estimate, but 9,801 waited 22+ days.
        -> Faster first deliveries are associated with higher retention. This holds after adjustment (see insight 35).
35. **The delivery-time association survives adjustment, and lateness adds nothing detectable on top of it.** Logistic regression on 71,834 customers (792 repeaters), adjusted for state, product category, order value and freight ratio: each extra week of first-delivery time has an odds ratio of 0.85 for a 90-day repeat purchase (95% CI 0.77-0.93, p < 0.001). Being late versus the promised date has an odds ratio of 1.02 (CI 0.67-1.57, p = 0.92), which is imprecise because only 36 late-group customers repeated. Order value (OR 0.98) and freight ratio (OR 0.97) show no association.
    -> The raw late-delivery gap in insight 33 appears to be carried by delivery time, since late orders are mostly slow orders. We cannot rule out a moderate independent effect of lateness. Association only: seller, product quality and the customer's city were not controlled for, and the log-linear form is an approximation.
36. **Revenue by category** (delivered orders, Jan 2017 to Aug 2018): the top 5 categories are health_beauty (9.3%), watches_gifts (8.8%), bed_bath_table (7.8%), sports_leisure (7.2%) and computers_accessories (6.7%). Together they make 39.9% of revenue, and the top 10 make 62.5%. Rank 10 is garden_tools (R$469,135), only R$1,955 ahead of toys (R$467,180), so their order is sensitive to the date window. Checked with sql/11_category_check.sql.
-> Prioritise stock and marketing for the top 5 categories, and treat garden_tools and toys as effectively tied.

- Build the dashboard (3 pages) from the exports in dashboard/data
- Optional: check whether the delivery effect on review scores also holds after adjustment
- Optional: weekly demand forecast