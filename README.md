# Olist E-commerce Analytics

End-to-end analysis of **96,203 delivered orders** from the Olist Brazilian marketplace (Jan 2017 - Aug 2018), covering revenue, delivery performance, customer satisfaction and retention. Built with **MySQL, Python (including a time-aware machine-learning model), Power BI and Excel**.

![Sales Overview dashboard](images/dashboard_page1.png)

## Business Problem

Olist connects small sellers to customers across Brazil. Management needs to know:

1. Which categories, states and months drive revenue?
2. How does delivery performance affect customer satisfaction?
3. How many customers come back, and which segments are most valuable?
4. Can we flag, when an order is placed, which orders are likely to arrive late?

## Key Metrics

| Metric | Value |
|---|---|
| Revenue | R$ 13.18 million |
| Delivered orders | 96,203 |
| Unique customers | 93,096 |
| Average order value | R$ 137.00 |
| Freight as % of revenue | 16.6% |
| Average delivery time | 12.5 days (median 10.2) |
| Late delivery rate | 8.1% |
| Average review score | 4.16 / 5 |

## Key Findings

| # | Finding | Evidence | Recommendation |
|---|---|---|---|
| 1 | **Late deliveries are strongly linked to low satisfaction** | Late orders score **1.73 points lower** (2.57 vs 4.30). 52.9% of late orders get 1-2 stars vs 9.1% of on-time orders. The gap persists within the same delivery-time band (e.g. 8-14 days: 3.63 late vs 4.32 on time) | Set realistic delivery estimates and review the sellers and states with the highest late rates |
| 2 | **Retention is very low** | Only **3.0%** of customers purchased more than once | Launch post-purchase offers and a loyalty programme for first-time buyers |
| 3 | **Revenue is concentrated** | The top 3 categories generate **25.9%** of revenue and the top 10 generate 62.5%. SP (Sao Paulo) alone contributes **38.4%** | Protect stock and delivery quality in the top categories; grow outside SP |
| 4 | **Regional delivery gap** | **MA** has the highest late rate (**19.6%**), followed by CE and BA | Prioritise logistics improvements in high-late states |
| 5 | **Repeat buyers are a small but high-spend group** | Loyal and Champions customers spend about **R$ 250-270** in total vs about R$ 136-140 for others, but they are only 3% of customers. Their first order is not larger (R$ 123 vs R$ 138), so the higher spend comes from buying again, not from bigger baskets | Convert more first-time buyers into repeat buyers |
| 6 | **Delivery speed drives reviews** | Orders delivered within 7 days average **4.42** stars; orders taking 22+ days average **3.10** | Set a delivery-time target (SLA) and track it by seller |

![Late delivery vs review](images/eda_06_late_vs_review.png)

## Dataset

- **Source:** [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle)
- **Size:** 9 CSV files, ~100K orders, 2016-2018. The analysis uses **Jan 2017 - Aug 2018** because the other months are incomplete.
- **Currency:** Brazilian Real (R$)
- The raw data is not included in this repository. Download it from Kaggle (see *How to Run*).

## Tools

| Area | Tools |
|---|---|
| Database | MySQL 8.0 (views, CTEs, window functions) |
| Analysis | Python (Pandas, NumPy, Matplotlib, Seaborn, SQLAlchemy) |
| Machine learning | scikit-learn (gradient boosting, logistic regression), time-ordered validation, bootstrap intervals |
| Visualisation | Power BI (DAX, date table), Excel (formula-driven summary with charts) |
| Version control | Git, GitHub |

## Project Structure

```
olist-ecommerce-analytics/
├── sql/
│   ├── 01_setup.sql          # database, tables, CSV load, indexes, views
│   └── 02_analysis.sql       # 17 analytical queries
├── notebooks/
│   ├── 03_eda_rfm.ipynb      # data quality, EDA, RFM, exports, insights
│   ├── 04_cohort_retention.ipynb  # cohort retention, time to second order
│   └── 05_late_delivery_model.ipynb  # late-delivery prediction, leakage-aware
├── dashboard/
│   └── olist_dashboard.pbix  # Power BI dashboard (2 pages)
├── excel/
│   └── olist_summary.xlsx    # small formula-driven summary workbook with charts
├── images/                   # charts and dashboard screenshots
├── data/                     # not tracked: raw and processed files
└── README.md
```

## Methodology

1. **Data modelling (MySQL):** loaded 9 tables and built three views (`v_order_review`, `v_sales`, `v_orders`) that apply one consistent set of business rules: delivered orders only, Jan 2017 - Aug 2018, customers identified by `customer_unique_id`.
2. **SQL analysis:** 17 queries covering KPIs, monthly growth (window functions), categories, delivery vs reviews, states, repeat customers (CTE), customer deciles, sellers (ranking), payments and order status.
3. **Python EDA:** 8 data-quality checks, 9 charts, and RFM segmentation (Recency, Frequency, Monetary).
4. **Dashboard (Power BI):** 2-page dashboard with DAX measures, reconciled to the SQL revenue.
5. **Excel:** a small summary workbook (5 sheets, formulas and charts) whose KPIs are checked against the SQL results.
6. **Cohort retention (Python):** monthly acquisition cohorts, time to second order, and repeat rate by first-delivery experience.
7. **Late-delivery prediction (Python, scikit-learn):** order-level risk model using only information known at purchase time, evaluated on two later time periods against baselines.

### Design decisions

- **Only delivered orders** are analysed, because cancelled and unavailable orders do not realise revenue.
- **`customer_unique_id`** is used for customer analysis, because `customer_id` changes with every order.
- **Views** hold the cleaning logic once, so SQL, Python and Power BI report identical numbers.
- **RFM frequency uses a business rule** (1 order, 2 orders, 3+ orders) instead of quintiles, because about 97% of customers ordered only once and quintiles would split identical customers at random.

## SQL Highlights

| Technique | Query |
|---|---|
| CTE | Repeat-customer rate (Q10) |
| Window functions (`LAG`, running total) | Month-over-month growth (Q3) |
| `RANK() OVER (PARTITION BY ...)` | Seller ranking by state (Q12) |
| `NTILE` | Customer revenue deciles (Q11) |
| Conditional aggregation | Late-delivery rate by seller (Q13) |

## Exploratory Analysis

| Delivery time vs review score | Late-delivery rate by state |
|---|---|
| ![Buckets](images/eda_07_bucket_vs_review.png) | ![States](images/eda_05_states.png) |

Other observations: revenue peaked in **November 2017** (R$ 987,648) and grew from R$ 111,798 in January 2017 to R$ 838,577 in August 2018. Monday is the busiest weekday and Saturday the quietest. 59.2% of orders receive 5 stars and 9.7% receive 1 star.

## RFM Customer Segmentation

| Segment | Customers | Share of customers | Share of revenue |
|---|---|---|---|
| Promising (recent first-time buyers) | 36,042 | 38.7% | 38.4% |
| At Risk | 36,081 | 38.8% | 37.1% |
| Lost | 18,184 | 19.5% | 19.0% |
| Loyal | 1,592 | 1.7% | 3.0% |
| Champions (recent repeat buyers) | 1,197 | 1.3% | 2.5% |

![RFM segments](images/eda_09_rfm_segments.png)

## Cohort Retention

Only 3.0% of customers ever order twice, so the cohort analysis looks at *when* they return and what is associated with returning (`notebooks/04_cohort_retention.ipynb`).

![Cohort retention heatmap](images/eda_10_cohort_heatmap.png)

| Finding | Evidence |
|---|---|
| Retention is flat and very low in every cohort | In any later month, about 0.2-0.5% of a cohort orders again (0.48% in month 1, 0.26% in month 3, 0.17% in month 12) |
| Those who return, return early | Median gap to the second order is 28 days; 50.9% of repeat buyers return within 30 days and 68.4% within 90 days |
| A late first delivery is associated with lower repeat rates | 2.98% repeat rate after a late first order vs 4.08% after an on-time one (z = 3.07; customers with at least 6 months of follow-up) |

![Repeat rate by first experience](images/eda_12_repeat_by_experience.png)

**Recommendation:** focus retention offers on the first 30-90 days after a first order, and prioritise customers whose first delivery was late.

## Late-Delivery Prediction

Notebook: `notebooks/05_late_delivery_model.ipynb`. Goal: rank orders by the risk of arriving after the promised date, **at the moment the order is placed**, so operations can act early.

**Method (leakage control)**
- Only information known at purchase time is used (promised delivery time, items, weight, freight, seller and customer state, calendar). Approval time, carrier dates, delivery date and reviews are excluded.
- History features (seller and route average delivery time) use only orders already delivered before the purchase moment. A test changes future outcomes and checks that past features do not move.
- Time-ordered evaluation on two later periods; a training order is used only if its delivery had already happened before the cut-off. Model choice is made on an inner validation window, not on the test period.
- Metrics for imbalanced data: PR-AUC against the base rate, ROC-AUC and the share of late orders caught in the top 10% of risk scores. Always predicting "on time" would already be about 92% accurate, so accuracy is not used.

![Late rate by month](images/eda_13_late_rate_by_month.png)

| Test period | Late rate | PR-AUC (model) | PR-AUC (base rate) | ROC-AUC | Late orders caught in top 10% |
|---|---|---|---|---|---|
| Jan-Mar 2018 | 14.6% | 0.322 | 0.146 | 0.713 | 28% (2.8x lift) |
| Apr-Aug 2018 | 6.0% | 0.126 | 0.060 | 0.736 | 24% (2.4x lift) |

![Cumulative gains](images/model_01_gains.png)

**Honest reading**
- The model finds real but modest signal: about 2x the base rate on PR-AUC in both periods, and it beats logistic regression clearly in the first period (PR-AUC gain +0.021 to +0.045, 95% interval over resampled days).
- In the second period it is **not** better than logistic regression, and a simple rule ("shortest promised delivery time first") has a higher PR-AUC (0.175) because promises shortened sharply in Aug 2018. The model ranks the full list better (ROC-AUC 0.736 vs 0.674) but not the very top.
- Delivery-time history helps in the first period and hurts in the second: seller and route behaviour changed over time. Recent late-rate features did not help and are not used.
- Most lateness is event-driven (Black Friday, strikes, holidays: monthly late rate ranges from 1.4% to 21.4%), which limits any order-level model.
- Both test periods were seen while exploring approaches before the final protocol was fixed, so the numbers may be mildly optimistic.

**Recommended use:** ranking/triage (for example, extra tracking or a more conservative estimate for the highest-risk 10% of orders), not calibrated probabilities. Next steps: seller-to-customer distance, a holiday calendar, rolling retraining and score calibration.

![Feature groups](images/model_02_ablation.png)

## Dashboard

A two-page Power BI dashboard built on the Python-exported data. All KPI values reconcile with the SQL results (revenue R$ 13,179,778; 96,203 orders).

**Page 1: Sales Overview** (revenue trend, top categories, top states, orders by weekday)

![Sales Overview](images/dashboard_page1.png)

**Page 2: Customers & Delivery** (RFM segments, late-delivery rate by state and by month, reviews of late vs on-time orders)

![Customers and Delivery](images/dashboard_page2.png)

**Excel summary:** `excel/olist_summary.xlsx` holds aggregated tables with formulas and charts; its KPI sheet checks revenue, orders, AOV and shares against the SQL and notebook results.

**Technical notes:** custom date table, DAX measures (revenue, AOV, late %, repeat-customer %, average review), synced slicers across pages, and a consistent colour rule (blue = normal, red = late or negative).

## How to Run

1. Download the dataset from Kaggle and place the 9 CSV files in `data/raw/`.
2. Open MySQL Workbench, enable `OPT_LOCAL_INFILE=1` in the connection's Advanced settings, and run `sql/01_setup.sql` (update the file path inside if needed).
3. Run the queries in `sql/02_analysis.sql` one by one.
4. Install the Python packages and run the notebook (it asks for your MySQL password at runtime and does not store it):

   ```
   pip install pandas numpy matplotlib seaborn sqlalchemy pymysql cryptography scikit-learn jupyter
   jupyter notebook notebooks/03_eda_rfm.ipynb
   ```

5. Notebooks `04_cohort_retention` and `05_late_delivery_model` do not need MySQL: `04` reads `data/processed/` (created by notebook 03) and `05` reads the raw CSVs in `data/raw/`.
6. Open `dashboard/olist_dashboard.pbix` in Power BI Desktop and point the data sources to `data/processed/` (these files are generated by the notebook, section 7).

## Limitations

- Data covers Brazil in 2017-2018 only.
- No cost or profit data, so margin analysis is not possible.
- Reviews exist only for part of the orders (823 of 109,872 delivered items have no review).
- The late-delivery model is a ranking tool with modest signal and unstable history features across periods (see its section); it is not a production system.
- Cohort and RFM analysis cover about 20 months, so long-term retention cannot be observed.
- RFM is based on a short period; some "Lost" customers may simply buy rarely.
- Findings are associations from observational data, not proven causal effects. Review scores exist only for customers who left a review.
- Revenue is the sum of item prices; freight is tracked separately.

## Author

**Man Patel**

[LinkedIn](https://linkedin.com/in/manpatel01) | [GitHub](https://github.com/man-patel14) | manp21891@gmail.com