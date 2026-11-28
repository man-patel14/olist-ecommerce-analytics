/* ==============================================================================
   PROJECT   : Olist E-commerce Analytics
   FILE      : 02_analysis.sql
   DATABASE  : MySQL 8.0+
   PURPOSE   : 17 analytical queries covering revenue, products, delivery,
               customers, sellers and payments.

   PREREQUISITE
     01_setup.sql has been executed successfully.

   HOW TO RUN
     Select ONE query and press Ctrl+Enter (executes the current statement).
     Do not run the whole file at once.

   DATA SCOPE
     All queries use the views v_sales / v_orders (delivered orders,
     Jan 2017 - Aug 2018), except Q15 and Q17, which use the raw tables
     (all orders / all reviews) by design.
     All monetary values are in Brazilian Real (R$).

   QUERY INDEX (17 queries, in order)
     A. Revenue and growth   : Q1  Overall KPIs
                               Q2  Monthly revenue, orders, AOV
                               Q3  Month-over-month growth, cumulative revenue
     B. Products             : Q4  Top 10 categories by revenue
                               Q5  Lowest-rated categories
     C. Delivery and reviews : Q6  Overall delivery performance
                               Q7  Late delivery vs review score  (KEY INSIGHT)
                               Q8  Delivery-time buckets vs review
                               Q9  State-wise performance
     D. Customers            : Q10 Repeat customers
                               Q11 Customer decile analysis
     E. Sellers              : Q12 Top 10 sellers with ranks
                               Q13 Sellers with highest late rate
     F. Payments / operations: Q14 Payment type split
                               Q15 Order status distribution
                               Q16 Orders by weekday
                               Q17 Review score distribution
   ============================================================================== */

USE olist_db;


/* ==============================================================================
   A. REVENUE AND GROWTH
   ============================================================================== */

/* ------------------------------------------------------------------------------
   Q1. Overall KPIs
   Purpose      : Headline business metrics for the period.
   Output       : 1 row, 5 columns
                  (revenue, orders, customers, aov, freight_pct_of_revenue)
   Business use : Top KPI cards. Revenue must match Power BI and Excel.
   ------------------------------------------------------------------------------ */
SELECT ROUND(SUM(price), 2)                              AS revenue,
       COUNT(DISTINCT order_id)                          AS orders,
       COUNT(DISTINCT customer_unique_id)                AS customers,
       ROUND(SUM(price) / COUNT(DISTINCT order_id), 2)   AS aov,
       ROUND(100 * SUM(freight_value) / SUM(price), 1)   AS freight_pct_of_revenue
FROM v_sales;


/* ------------------------------------------------------------------------------
   Q2. Monthly revenue, orders and average order value
   Purpose      : Monthly trend of the business.
   Output       : 20 rows (2017-01 to 2018-08), 4 columns
                  (purchase_month, revenue, orders, aov)
   Business use : Line chart of monthly revenue; identify peak months.
   ------------------------------------------------------------------------------ */
SELECT purchase_month,
       ROUND(SUM(price), 2)                              AS revenue,
       COUNT(DISTINCT order_id)                          AS orders,
       ROUND(SUM(price) / COUNT(DISTINCT order_id), 2)   AS aov
FROM v_sales
GROUP BY purchase_month
ORDER BY purchase_month;


/* ------------------------------------------------------------------------------
   Q3. Month-over-month growth and cumulative revenue (window functions)
   Purpose      : Measure growth rate and running total.
   Output       : 20 rows, 4 columns
                  (purchase_month, revenue, mom_pct, cumulative_revenue)
                  mom_pct is NULL for the first month.
   Business use : Growth story; strongest and weakest months.
   ------------------------------------------------------------------------------ */
WITH m AS (
  SELECT purchase_month, SUM(price) AS rev
  FROM v_sales
  GROUP BY purchase_month
)
SELECT purchase_month,
       ROUND(rev, 2) AS revenue,
       ROUND(100 * (rev - LAG(rev) OVER (ORDER BY purchase_month))
                 / LAG(rev) OVER (ORDER BY purchase_month), 1) AS mom_pct,
       ROUND(SUM(rev) OVER (ORDER BY purchase_month), 2)       AS cumulative_revenue
FROM m
ORDER BY purchase_month;


/* ==============================================================================
   B. PRODUCTS
   ============================================================================== */

/* ------------------------------------------------------------------------------
   Q4. Top 10 categories by revenue with revenue share
   Purpose      : Identify the categories that drive the business.
   Output       : 10 rows, 4 columns
                  (category, revenue, items_sold, share_pct)
   Business use : Bar chart; revenue concentration discussion.
   ------------------------------------------------------------------------------ */
SELECT category,
       ROUND(SUM(price), 2)                                 AS revenue,
       COUNT(*)                                             AS items_sold,
       ROUND(100 * SUM(price) / SUM(SUM(price)) OVER (), 1) AS share_pct
FROM v_sales
GROUP BY category
ORDER BY revenue DESC
LIMIT 10;


/* ------------------------------------------------------------------------------
   Q5. Lowest-rated categories and their freight burden (minimum 200 items)
   Purpose      : Find categories with customer-satisfaction problems.
   Output       : Up to 10 rows, 4 columns
                  (category, items, avg_review, freight_pct_of_price)
   Business use : Quality and logistics improvement priorities.
   ------------------------------------------------------------------------------ */
SELECT category,
       COUNT(*)                                          AS items,
       ROUND(AVG(review_score), 2)                       AS avg_review,
       ROUND(100 * SUM(freight_value) / SUM(price), 1)   AS freight_pct_of_price
FROM v_sales
GROUP BY category
HAVING COUNT(*) >= 200
ORDER BY avg_review ASC
LIMIT 10;


/* ==============================================================================
   C. DELIVERY AND REVIEWS
   ============================================================================== */

/* ------------------------------------------------------------------------------
   Q6. Overall delivery performance
   Purpose      : Baseline delivery speed, lateness and satisfaction.
   Output       : 1 row, 3 columns
                  (avg_delivery_days, late_pct, avg_review)
   Business use : Delivery KPI cards.
   ------------------------------------------------------------------------------ */
SELECT ROUND(AVG(delivery_days), 1)  AS avg_delivery_days,
       ROUND(100 * AVG(is_late), 1)  AS late_pct,
       ROUND(AVG(review_score), 2)   AS avg_review
FROM v_orders;


/* ------------------------------------------------------------------------------
   Q7. Impact of late delivery on review score  (KEY INSIGHT)
   Purpose      : Quantify how lateness affects customer satisfaction.
   Output       : 2 rows (Late, On time), 4 columns
                  (delivery_status, orders, avg_review, pct_low_reviews)
   Business use : Headline finding: the review-score gap between late and
                  on-time orders.
   ------------------------------------------------------------------------------ */
SELECT delivery_status,
       COUNT(*)                               AS orders,
       ROUND(AVG(review_score), 2)            AS avg_review,
       ROUND(100 * AVG(review_score <= 2), 1) AS pct_low_reviews
FROM v_orders
GROUP BY delivery_status;


/* ------------------------------------------------------------------------------
   Q8. Delivery-time buckets versus review score
   Purpose      : Show how satisfaction falls as delivery time increases.
   Output       : 4 rows, 3 columns
                  (bucket, orders, avg_review)
   Business use : Evidence for a delivery-time target (SLA).
   ------------------------------------------------------------------------------ */
SELECT CASE WHEN delivery_days <= 7  THEN '1) 0-7 days'
            WHEN delivery_days <= 14 THEN '2) 8-14 days'
            WHEN delivery_days <= 21 THEN '3) 15-21 days'
            ELSE                          '4) 22+ days' END AS bucket,
       COUNT(*)                          AS orders,
       ROUND(AVG(review_score), 2)       AS avg_review
FROM v_orders
GROUP BY bucket
ORDER BY bucket;


/* ------------------------------------------------------------------------------
   Q9. State-wise performance
   Purpose      : Compare regions on volume, revenue, speed and satisfaction.
   Output       : 27 rows (one per state), 6 columns
                  (customer_state, orders, revenue, avg_days, late_pct, avg_review)
   Business use : Regional logistics priorities; state-level charts.
   ------------------------------------------------------------------------------ */
SELECT customer_state,
       COUNT(*)                        AS orders,
       ROUND(SUM(revenue), 2)          AS revenue,
       ROUND(AVG(delivery_days), 1)    AS avg_days,
       ROUND(100 * AVG(is_late), 1)    AS late_pct,
       ROUND(AVG(review_score), 2)     AS avg_review
FROM v_orders
GROUP BY customer_state
ORDER BY revenue DESC;


/* ==============================================================================
   D. CUSTOMERS
   ============================================================================== */

/* ------------------------------------------------------------------------------
   Q10. Repeat customers (CTE)
   Purpose      : Measure customer retention.
   Output       : 1 row, 4 columns
                  (customers, repeat_customers, repeat_pct, repeat_revenue_pct)
   Business use : Retention opportunity. repeat_pct shows how few customers
                  return (expected to be a low single-digit percentage).
   ------------------------------------------------------------------------------ */
WITH c AS (
  SELECT customer_unique_id,
         COUNT(*)      AS n,
         SUM(revenue)  AS rev
  FROM v_orders
  GROUP BY customer_unique_id
)
SELECT COUNT(*)                                                      AS customers,
       SUM(n > 1)                                                    AS repeat_customers,
       ROUND(100 * SUM(n > 1) / COUNT(*), 2)                         AS repeat_pct,
       ROUND(100 * SUM(CASE WHEN n > 1 THEN rev END) / SUM(rev), 1)  AS repeat_revenue_pct
FROM c;


/* ------------------------------------------------------------------------------
   Q11. Customer decile analysis
   Purpose      : Show how concentrated revenue is across customers.
   Output       : 10 rows (decile 1 = top 10% of customers), 4 columns
                  (decile, customers, revenue, share_pct)
   Business use : Pareto-style insight on high-value customers.
   ------------------------------------------------------------------------------ */
WITH c AS (
  SELECT customer_unique_id,
         SUM(revenue)                                  AS rev,
         NTILE(10) OVER (ORDER BY SUM(revenue) DESC)   AS decile
  FROM v_orders
  GROUP BY customer_unique_id
)
SELECT decile,
       COUNT(*)                                          AS customers,
       ROUND(SUM(rev), 2)                                AS revenue,
       ROUND(100 * SUM(rev) / SUM(SUM(rev)) OVER (), 1)  AS share_pct
FROM c
GROUP BY decile
ORDER BY decile;


/* ==============================================================================
   E. SELLERS
   ============================================================================== */

/* ------------------------------------------------------------------------------
   Q12. Top 10 sellers with overall rank and state-wise rank
   Purpose      : Identify the highest-revenue sellers (window functions).
   Output       : 10 rows, 6 columns
                  (seller_id, seller_state, revenue, orders, overall_rank, state_rank)
   Business use : Key-seller management; seller concentration.
   ------------------------------------------------------------------------------ */
WITH s AS (
  SELECT seller_id,
         seller_state,
         ROUND(SUM(price), 2)       AS revenue,
         COUNT(DISTINCT order_id)   AS orders
  FROM v_sales
  GROUP BY seller_id, seller_state
)
SELECT seller_id,
       seller_state,
       revenue,
       orders,
       RANK() OVER (ORDER BY revenue DESC)                            AS overall_rank,
       RANK() OVER (PARTITION BY seller_state ORDER BY revenue DESC)  AS state_rank
FROM s
ORDER BY revenue DESC
LIMIT 10;


/* ------------------------------------------------------------------------------
   Q13. Sellers with the highest late-delivery rate (minimum 50 orders)
   Purpose      : Find sellers who hurt delivery performance.
   Output       : Up to 10 rows, 5 columns
                  (seller_id, seller_state, orders, late_pct, avg_review)
   Business use : Seller performance management and corrective action.
   ------------------------------------------------------------------------------ */
SELECT seller_id,
       seller_state,
       COUNT(DISTINCT order_id) AS orders,
       ROUND(100 * COUNT(DISTINCT CASE WHEN is_late = 1 THEN order_id END)
                 / COUNT(DISTINCT order_id), 1) AS late_pct,
       ROUND(AVG(review_score), 2)              AS avg_review
FROM v_sales
GROUP BY seller_id, seller_state
HAVING COUNT(DISTINCT order_id) >= 50
ORDER BY late_pct DESC
LIMIT 10;


/* ==============================================================================
   F. PAYMENTS AND OPERATIONS
   ============================================================================== */

/* ------------------------------------------------------------------------------
   Q14. Payment type split
   Purpose      : Understand how customers pay.
   Output       : 4-5 rows, 5 columns
                  (payment_type, orders, amount, share_pct, avg_installments)
   Note         : Payment amounts include freight, so the total is slightly
                  higher than product revenue (Q1).
   Business use : Payment mix and instalment behaviour.
   ------------------------------------------------------------------------------ */
SELECT p.payment_type,
       COUNT(DISTINCT p.order_id)             AS orders,
       ROUND(SUM(p.payment_value), 2)         AS amount,
       ROUND(100 * SUM(p.payment_value) / SUM(SUM(p.payment_value)) OVER (), 1) AS share_pct,
       ROUND(AVG(p.payment_installments), 1)  AS avg_installments
FROM order_payments p
JOIN v_orders vo ON vo.order_id = p.order_id
GROUP BY p.payment_type
ORDER BY amount DESC;


/* ------------------------------------------------------------------------------
   Q15. Order status distribution (all orders, no filters)
   Purpose      : Measure cancellations and unavailable orders.
   Output       : 8 rows, 3 columns
                  (order_status, orders, pct)
   Business use : Operational health; delivered share of all orders.
   ------------------------------------------------------------------------------ */
SELECT order_status,
       COUNT(*)                                         AS orders,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM orders
GROUP BY order_status
ORDER BY orders DESC;


/* ------------------------------------------------------------------------------
   Q16. Orders by weekday
   Purpose      : Find the weekly buying pattern.
   Output       : 7 rows (Sunday to Saturday), 2 columns (weekday, orders)
   Business use : Campaign and staffing timing.
   ------------------------------------------------------------------------------ */
SELECT DAYNAME(purchase_ts) AS weekday,
       COUNT(*)             AS orders
FROM v_orders
GROUP BY DAYOFWEEK(purchase_ts), DAYNAME(purchase_ts)
ORDER BY DAYOFWEEK(purchase_ts);


/* ------------------------------------------------------------------------------
   Q17. Review score distribution (all reviews, no filters)
   Purpose      : Overall customer-satisfaction profile.
   Output       : 5 rows (scores 1 to 5), 3 columns (review_score, n, pct)
   Business use : Satisfaction chart; share of 5-star and 1-star reviews.
   ------------------------------------------------------------------------------ */
SELECT review_score,
       COUNT(*)                                         AS n,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM order_reviews
GROUP BY review_score
ORDER BY review_score;


