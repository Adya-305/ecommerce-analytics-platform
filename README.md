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
- [x] Environment setup
- [x] Data loading
- [x] Cleaning and quality checks
- [x] SQL KPI analysis
- [ ] Customer analysis (cohorts, RFM)
- [ ] EDA and hypothesis tests
- [ ] ML models
- [ ] Dashboard
- [ ] Streamlit app