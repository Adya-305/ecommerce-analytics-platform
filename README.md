# E-Commerce Analytics Platform (Olist)

End-to-end analysis of the public Olist Brazilian e-commerce dataset (about 100K orders, 2016 to 2018, 9 related tables): SQL cleaning, customer segmentation, a repeat-purchase model and a Power BI dashboard.

**Live app:** [Ask the data a question](https://ecommerce-analytics-platform-xxepgsh5rvzrv4s4jbevlh.streamlit.app/)

The app turns a plain-English question into SQL with Gemini, shows the query, and runs it read-only.

## Key findings
Window: Jan 2017 to Aug 2018, delivered orders. All relationships are associations, not proof of cause.

- **Growth has plateaued.** Jan to Aug 2018 revenue was 2.4x the same months of 2017, but monthly revenue stayed at R$0.83M to 0.98M since Jan 2018.
- **Most customers buy once.** 97.0% of 93,104 customers placed a single order.
- **Value is concentrated.** One-time customers spending above about R$110 are 38% of customers and 72.5% of revenue.
- **Late delivery goes with poor reviews.** Average score is 2.27 late vs 4.29 on time; 62.4% vs 9.2% give 1 to 2 stars.
- **Slower delivery goes with fewer repeats.** After adjusting for state, category, order value and freight, each extra delivery week had 15% lower odds of a 90-day repeat (OR 0.85, 95% CI 0.77 to 0.93).
- **Repeat purchase is hard to predict.** Logistic regression reached 1.5x lift in the top 10% (95% CI 1.2 to 1.9), a weak signal.

## Dashboard
![Executive overview](reports/dashboard_page1.png)
![Customers](reports/dashboard_page2.png)
![Delivery and reviews](reports/dashboard_page3.png)

## Architecture
```mermaid
flowchart LR
  A[Raw CSVs] --> B[DuckDB] --> C[SQL cleaning and analysis]
  C --> D[Python: EDA, RFM, models]
  C --> E[Exports] --> F[Power BI]
  D --> E
  E --> G[App database] --> H[Streamlit app]
  I[Gemini API] --> H
```

## How to run
1. Download the Olist dataset from Kaggle and put the 9 CSVs in `data/raw/`.
2. Run:
```powershell
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
python load_data.py
python build_tables.py sql/02_build_clean_tables.sql
python build_tables.py sql/09_build_model_data.sql
```
3. Run `notebooks/02_rfm.ipynb` (creates the segment file).
4. Run `python export_dashboard_data.py`.

## Definitions
- **Revenue:** item prices excluding freight, delivered orders, in Brazilian reais.
- **Customer:** `customer_unique_id`.
- **Repeat purchase:** a new order after the first delivery and within 90 days of it.
- **RFM frequency:** distinct purchase days (1, 2, 3+).

## Run the app locally
1. Complete the steps above, then run `python app/build_app_db.py`.
2. Create `.streamlit/secrets.toml` containing `GEMINI_API_KEY = "your-key"` (never commit it).
3. Run `streamlit run app/streamlit_app.py`.

Only your question and the table descriptions are sent to Google, not the data rows.

## Limitations
- Seller, product quality and customer city are not controlled for.
- The repeat model is only slightly better than random; its training and test periods overlap slightly.
- Segment revenue is historical spend, not lifetime value.
- Cohort retention is under 1% per month, so colour differences in the matrix are between very small numbers.

## Status
- [x] Data cleaning and SQL analysis
- [x] Segmentation and repeat-purchase model
- [x] Power BI dashboard (3 pages)
- [x] Natural-language SQL app (Streamlit)
- [x] Deployment

Data: Brazilian E-Commerce Public Dataset by Olist (Kaggle), CC BY-NC-SA 4.0.