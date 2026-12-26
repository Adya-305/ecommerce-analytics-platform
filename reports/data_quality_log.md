# Data Quality Log

| # | Check | Finding | Decision |
|---|-------|---------|----------|
| 1 | Order status mix | 96,478 of 99,441 orders (97.0%) delivered; 2,963 (3.0%) canceled, unavailable, or still in progress | Use delivered orders only for revenue, delivery, and review analysis |
| 2 | Orders with multiple payments | 2,961 orders have more than one payment row | Aggregate payments to one row per order before joining, to avoid double-counting revenue |
| 3 | Products missing category | 610 products have no category name | Label as 'unknown' and keep them in the analysis |
| 4 | Invalid price or freight values | 0 rows with price <= 0 or negative freight | No cleaning needed |
| 5 | Duplicate orders | 0 (99,441 rows, 99,441 unique order IDs) | No action |
| 6 | customer_id vs real customers | 99,441 customer IDs map to 96,096 unique people | Use customer_unique_id for retention, RFM, and repeat analysis |
| 7 | Missing timestamps | 160 missing approval, 1,783 missing carrier date, 2,965 missing delivery date | Keep orders; exclude from delivery analysis |
| 8 | Delivered orders without delivery date | 8 orders | Flag and exclude from delivery-time analysis |
| 9 | Date coverage | 2016-09-04 to 2018-10-17 | Check monthly volumes and exclude sparse or partial months from trends |
| 10 | Orders with multiple reviews | 547 orders | Keep the most recent review per order |
| 11 | Clean master table validation | order_master has 99,441 rows and 99,441 unique orders, so no join duplication | Use order_master for all later analysis |
| 12 | Sparse months | Sep-Dec 2016 has 329 orders in total and Nov 2016 is missing. Sep-Oct 2018 has 20 orders (data cutoff) | Restrict trend and forecast analysis to Jan 2017 - Aug 2018 |
| 13 | Missing reviews | 646 valid delivered orders (0.7%) have no review | Keep for revenue analysis and exclude from review analysis |
| 14 | Seasonality | Nov 2017 spike (7,544 orders) coincides with Black Friday | Keep as a genuine event and note it in the forecasting section |

## Metric definitions
- **Revenue:** sum of item prices (excluding freight) on delivered orders
- **Order:** one order_id, delivered status only unless stated
- **Customer:** one customer_unique_id (not customer_id)
- **Analysis window:** Jan 2017 - Aug 2018 (earlier and later months have too little data)

# Key Insights from the SQL KPI Analysis
Scope: delivered orders, Jan 2017 - Aug 2018. Revenue = item prices excluding freight (R$).

1. **Growth has plateaued.** Jan-Aug 2018 revenue (~R$7.2M) was ~2.4x the same months of 2017, but monthly revenue has been flat at R$0.83-0.98M since Jan 2018.
   -> Growth is no longer coming from new volume, so investigate acquisition and retention.
2. **Growth was volume-driven.** Average order value stayed between R$124 and R$149 throughout.
   -> Test basket-size levers such as bundles and free-shipping thresholds.
3. **Black Friday drives a major spike.** Nov 2017 had 7,289 orders (+52.4% revenue MoM), then fell 26.5% in December.
   -> Plan inventory and logistics for November, and make the forecast model seasonality-aware.
4. **Category mix is diversified.** Top 5 categories = 39.8% of revenue, top 10 = 62.4%. watches_gifts earns ~R$212 per order versus ~R$110 for bed_bath_table.
   -> Treat high-ticket and high-volume categories differently in promotions.
5. **Revenue is geographically concentrated.** SP, RJ, and MG = 63.3% of revenue, top 10 states = 87.6%.
   -> Prioritize marketing and logistics there, and check delivery performance elsewhere.
6. **Seller base is not concentrated.** Top 10 sellers = ~13% of revenue (largest = 1.7%).
   -> Low dependency risk on any single seller.