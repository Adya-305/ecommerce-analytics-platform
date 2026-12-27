# E-Commerce Analytics Platform

## Business context
Olist is a Brazilian online marketplace connecting small sellers to customers.
This project plays the role of the company's analytics team, using ~100K orders
(2016-2018) to answer key business questions and support decisions.

## Business questions
1. Where does revenue come from, and how is it trending?
2. Which customers are most valuable, and which are at risk of churning?
3. How do delivery delays affect customer satisfaction?
4. Which customers are likely to purchase again within 90 days?
5. How much demand should we expect in upcoming months?

## Approach
SQL (DuckDB) -> Python (pandas, statistics) -> ML (scikit-learn, XGBoost, Prophet)
-> Power BI dashboard -> Streamlit app with natural-language querying

## Metric definitions
- **Revenue:** sum of item prices (excluding freight) on delivered orders, in Brazilian reais (R$)
- **Order:** one order_id, delivered status only unless stated
- **Customer:** one customer_unique_id (not customer_id)
- **Analysis window:** Jan 2017 - Aug 2018 (earlier and later months have too little data)

## Status
- [x] Environment, data loading, cleaning and quality checks
- [x] SQL analysis (KPIs, customer behaviour, repeat timing)
- [x] EDA and hypothesis tests (delivery vs reviews, delivery vs repeat purchase)
- [x] Modified RFM segmentation with K-Means cross-check
- [x] Repeat-purchase model (time-based split, bootstrap confidence intervals)
- [ ] Power BI dashboard
- [ ] Streamlit natural-language query app
- [ ] Demand forecast (optional)

## How to run
The raw data and database are not stored in this repo.
1. Download the Olist dataset from Kaggle ("Brazilian E-Commerce Public Dataset by Olist") and put the 9 CSVs in `data/raw/`.
2. `pip install -r requirements.txt`
3. `python load_data.py`
4. `python build_tables.py sql/02_build_clean_tables.sql`
5. `python build_tables.py sql/09_build_model_data.sql`
6. Run `notebooks/02_rfm.ipynb` (it writes `data/processed/rfm_segments.csv`), then `python export_dashboard_data.py`.
7. Notebooks `01_eda` and `03_model` can then be run in any order.

Full findings, quality checks and decisions: `reports/data_quality_log.md`.