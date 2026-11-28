/* ==============================================================================
   PROJECT   : Olist E-commerce Analytics
   FILE      : 01_setup.sql
   DATABASE  : MySQL 8.0+
   PURPOSE   : Create the database, load the 9 Olist CSV files, add indexes
               and build the analytical views used by SQL, Python and Power BI.

   PREREQUISITES
     1. The 9 CSV files are stored in:  C:/olist-analytics/data/raw/
     2. MySQL Workbench connection has the option OPT_LOCAL_INFILE=1
        (Edit Connection > Advanced > Others), and Workbench was reconnected.
     3. If your folder is different, use Find & Replace on the path
        'C:/olist-analytics/data/raw/'. Always use forward slashes (/).

   HOW TO RUN
     Execute the entire script at once (Ctrl+Shift+Enter).
     The script is re-runnable: existing objects are dropped and recreated.

   EXPECTED RESULT
     Row-count table (Section 5) followed by two validation queries (Section 6.4).
   ============================================================================== */


/* ==============================================================================
   SECTION 0: ENVIRONMENT CHECK
   Output  : 1 row, 1 column (mysql_version), e.g. 8.0.46
   ============================================================================== */
SELECT VERSION() AS mysql_version;
SET GLOBAL local_infile = 1;


/* ==============================================================================
   SECTION 1: DATABASE
   ============================================================================== */
CREATE DATABASE IF NOT EXISTS olist_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE olist_db;


/* ==============================================================================
   SECTION 2: TABLE DEFINITIONS
   ============================================================================== */

-- 2.0 Drop existing objects (dependency order: views first, then tables)
DROP VIEW  IF EXISTS v_orders;
DROP VIEW  IF EXISTS v_sales;
DROP VIEW  IF EXISTS v_order_review;
DROP TABLE IF EXISTS geolocation;
DROP TABLE IF EXISTS order_reviews;
DROP TABLE IF EXISTS order_payments;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS sellers;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS category_translation;

-- 2.1 Category translation (Portuguese -> English)
CREATE TABLE category_translation (
  product_category_name          VARCHAR(100) PRIMARY KEY,
  product_category_name_english  VARCHAR(100)
);

-- 2.2 Customers (customer_id changes per order; customer_unique_id identifies the person)
CREATE TABLE customers (
  customer_id               VARCHAR(32) PRIMARY KEY,
  customer_unique_id        VARCHAR(32),
  customer_zip_code_prefix  INT,
  customer_city             VARCHAR(100),
  customer_state            CHAR(2)
);

-- 2.3 Sellers
CREATE TABLE sellers (
  seller_id               VARCHAR(32) PRIMARY KEY,
  seller_zip_code_prefix  INT,
  seller_city             VARCHAR(100),
  seller_state            CHAR(2)
);

-- 2.4 Products (the "lenght" spelling is part of the original dataset)
CREATE TABLE products (
  product_id                  VARCHAR(32) PRIMARY KEY,
  product_category_name       VARCHAR(100),
  product_name_lenght         INT,
  product_description_lenght  INT,
  product_photos_qty          INT,
  product_weight_g            INT,
  product_length_cm           INT,
  product_height_cm           INT,
  product_width_cm            INT
);

-- 2.5 Orders
CREATE TABLE orders (
  order_id                       VARCHAR(32) PRIMARY KEY,
  customer_id                    VARCHAR(32),
  order_status                   VARCHAR(20),
  order_purchase_timestamp       DATETIME,
  order_approved_at              DATETIME,
  order_delivered_carrier_date   DATETIME,
  order_delivered_customer_date  DATETIME,
  order_estimated_delivery_date  DATETIME
);

-- 2.6 Order items (one row per item in an order)
CREATE TABLE order_items (
  order_id             VARCHAR(32),
  order_item_id        INT,
  product_id           VARCHAR(32),
  seller_id            VARCHAR(32),
  shipping_limit_date  DATETIME,
  price                DECIMAL(10,2),
  freight_value        DECIMAL(10,2),
  PRIMARY KEY (order_id, order_item_id)
);

-- 2.7 Order payments (an order can have multiple payment rows)
CREATE TABLE order_payments (
  order_id              VARCHAR(32),
  payment_sequential    INT,
  payment_type          VARCHAR(20),
  payment_installments  INT,
  payment_value         DECIMAL(10,2)
);

-- 2.8 Order reviews (no primary key: review_id contains duplicates)
CREATE TABLE order_reviews (
  review_id                VARCHAR(32),
  order_id                 VARCHAR(32),
  review_score             INT,
  review_comment_title     TEXT,
  review_comment_message   TEXT,
  review_creation_date     DATETIME,
  review_answer_timestamp  DATETIME
);

-- 2.9 Geolocation (not used in the analysis; loaded for completeness)
CREATE TABLE geolocation (
  geolocation_zip_code_prefix  INT,
  geolocation_lat              DOUBLE,
  geolocation_lng              DOUBLE,
  geolocation_city             VARCHAR(100),
  geolocation_state            CHAR(2)
);


/* ==============================================================================
   SECTION 3: DATA LOAD (CSV -> TABLES)
   Notes:
     - TRIM(TRAILING '\r') on the last column makes the load work with both
       Windows (\r\n) and Unix (\n) line endings.
     - NULLIF(..., '') converts empty CSV values into proper NULLs.
   ============================================================================== */

-- 3.1 category_translation  (expected: 71 rows)
LOAD DATA LOCAL INFILE 'C:/olist-analytics/data/raw/product_category_name_translation.csv'
INTO TABLE category_translation
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(product_category_name, @en)
SET product_category_name_english = TRIM(TRAILING '\r' FROM @en);

-- 3.2 customers  (expected: 99,441 rows)
LOAD DATA LOCAL INFILE 'C:/olist-analytics/data/raw/olist_customers_dataset.csv'
INTO TABLE customers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, @st)
SET customer_state = TRIM(TRAILING '\r' FROM @st);

-- 3.3 sellers  (expected: 3,095 rows)
LOAD DATA LOCAL INFILE 'C:/olist-analytics/data/raw/olist_sellers_dataset.csv'
INTO TABLE sellers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(seller_id, seller_zip_code_prefix, seller_city, @st)
SET seller_state = TRIM(TRAILING '\r' FROM @st);

-- 3.4 products  (expected: 32,951 rows; empty values are stored as NULL)
LOAD DATA LOCAL INFILE 'C:/olist-analytics/data/raw/olist_products_dataset.csv'
INTO TABLE products
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(product_id, @cat, @a, @b, @c, @d, @e, @f, @g)
SET product_category_name       = NULLIF(@cat,''),
    product_name_lenght         = NULLIF(@a,''),
    product_description_lenght  = NULLIF(@b,''),
    product_photos_qty          = NULLIF(@c,''),
    product_weight_g            = NULLIF(@d,''),
    product_length_cm           = NULLIF(@e,''),
    product_height_cm           = NULLIF(@f,''),
    product_width_cm            = NULLIF(TRIM(TRAILING '\r' FROM @g),'');

-- 3.5 orders  (expected: 99,441 rows; empty dates are stored as NULL)
LOAD DATA LOCAL INFILE 'C:/olist-analytics/data/raw/olist_orders_dataset.csv'
INTO TABLE orders
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, customer_id, order_status, order_purchase_timestamp,
 @appr, @carr, @deliv, @est)
SET order_approved_at              = NULLIF(@appr,''),
    order_delivered_carrier_date   = NULLIF(@carr,''),
    order_delivered_customer_date  = NULLIF(@deliv,''),
    order_estimated_delivery_date  = NULLIF(TRIM(TRAILING '\r' FROM @est),'');

-- 3.6 order_items  (expected: 112,650 rows)
LOAD DATA LOCAL INFILE 'C:/olist-analytics/data/raw/olist_order_items_dataset.csv'
INTO TABLE order_items
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, order_item_id, product_id, seller_id, shipping_limit_date, price, @fr)
SET freight_value = TRIM(TRAILING '\r' FROM @fr);

-- 3.7 order_payments  (expected: 103,886 rows)
LOAD DATA LOCAL INFILE 'C:/olist-analytics/data/raw/olist_order_payments_dataset.csv'
INTO TABLE order_payments
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, payment_sequential, payment_type, payment_installments, @pv)
SET payment_value = TRIM(TRAILING '\r' FROM @pv);

-- 3.8 order_reviews  (expected: ~99,224 rows; comments may contain quotes and line breaks)
LOAD DATA LOCAL INFILE 'C:/olist-analytics/data/raw/olist_order_reviews_dataset.csv'
INTO TABLE order_reviews
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(review_id, order_id, review_score, review_comment_title,
 review_comment_message, review_creation_date, @ans)
SET review_answer_timestamp = NULLIF(TRIM(TRAILING '\r' FROM @ans),'');

-- 3.9 geolocation  (expected: ~1,000,163 rows; takes 1-2 minutes)
-- Optional: this table is not used in the analysis. Comment out this block to skip it.
LOAD DATA LOCAL INFILE 'C:/olist-analytics/data/raw/olist_geolocation_dataset.csv'
INTO TABLE geolocation
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, @st)
SET geolocation_state = TRIM(TRAILING '\r' FROM @st);


/* ==============================================================================
   SECTION 4: INDEXES
   Purpose : speed up the joins and filters used in the analysis queries.
   ============================================================================== */
CREATE INDEX idx_orders_customer     ON orders(customer_id);
CREATE INDEX idx_orders_status_date  ON orders(order_status, order_purchase_timestamp);
CREATE INDEX idx_items_product       ON order_items(product_id);
CREATE INDEX idx_items_seller        ON order_items(seller_id);
CREATE INDEX idx_pay_order           ON order_payments(order_id);
CREATE INDEX idx_rev_order           ON order_reviews(order_id);
CREATE INDEX idx_cust_unique         ON customers(customer_unique_id);


/* ==============================================================================
   SECTION 5: ROW-COUNT VALIDATION
   Output  : 9 rows, 2 columns (tbl, n). Expected values are shown on the right.
   ============================================================================== */
SELECT 'customers'            AS tbl, COUNT(*) AS n FROM customers            UNION ALL  -- 99,441
SELECT 'sellers'                    , COUNT(*)      FROM sellers              UNION ALL  -- 3,095
SELECT 'products'                   , COUNT(*)      FROM products             UNION ALL  -- 32,951
SELECT 'orders'                     , COUNT(*)      FROM orders               UNION ALL  -- 99,441
SELECT 'order_items'                , COUNT(*)      FROM order_items          UNION ALL  -- 112,650
SELECT 'order_payments'             , COUNT(*)      FROM order_payments       UNION ALL  -- 103,886
SELECT 'order_reviews'              , COUNT(*)      FROM order_reviews        UNION ALL  -- ~99,224
SELECT 'category_translation'       , COUNT(*)      FROM category_translation UNION ALL  -- 71
SELECT 'geolocation'                , COUNT(*)      FROM geolocation;                    -- ~1,000,163


/* ==============================================================================
   SECTION 6: ANALYTICAL VIEWS
   Business rules applied in all views:
     - Only delivered orders with a delivery date are included.
     - Period: January 2017 to August 2018 (other months are incomplete).
     - A customer is identified by customer_unique_id, not customer_id.
     - Revenue = SUM(price). Freight is tracked separately.
   ============================================================================== */

-- 6.1 v_order_review : one review score per order (some orders have two reviews)
CREATE OR REPLACE VIEW v_order_review AS
SELECT order_id,
       AVG(review_score) AS review_score
FROM order_reviews
GROUP BY order_id;

-- 6.2 v_sales : item-level fact table (1 row = 1 order item)
CREATE OR REPLACE VIEW v_sales AS
SELECT oi.order_id,
       oi.order_item_id,
       o.order_purchase_timestamp                          AS purchase_ts,
       DATE(o.order_purchase_timestamp)                    AS purchase_date,
       DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')    AS purchase_month,
       cu.customer_unique_id,
       cu.customer_state,
       cu.customer_city,
       COALESCE(t.product_category_name_english,
                pr.product_category_name, 'unknown')       AS category,
       oi.seller_id,
       se.seller_state,
       oi.price,
       oi.freight_value,
       ROUND(TIMESTAMPDIFF(HOUR, o.order_purchase_timestamp,
                           o.order_delivered_customer_date) / 24, 1) AS delivery_days,
       CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
            THEN 1 ELSE 0 END                              AS is_late,
       CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
            THEN 'Late' ELSE 'On time' END                 AS delivery_status,
       rv.review_score
FROM order_items oi
JOIN orders o      ON o.order_id     = oi.order_id
JOIN customers cu  ON cu.customer_id = o.customer_id
JOIN sellers se    ON se.seller_id   = oi.seller_id
JOIN products pr   ON pr.product_id  = oi.product_id
LEFT JOIN category_translation t ON t.product_category_name = pr.product_category_name
LEFT JOIN v_order_review rv      ON rv.order_id = oi.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp <  '2018-09-01';

-- 6.3 v_orders : order-level fact table (1 row = 1 order)
CREATE OR REPLACE VIEW v_orders AS
SELECT order_id,
       MIN(purchase_ts)         AS purchase_ts,
       MIN(purchase_month)      AS purchase_month,
       MIN(customer_unique_id)  AS customer_unique_id,
       MIN(customer_state)      AS customer_state,
       SUM(price)               AS revenue,
       SUM(freight_value)       AS freight,
       COUNT(*)                 AS items,
       MAX(delivery_days)       AS delivery_days,
       MAX(is_late)             AS is_late,
       MIN(delivery_status)     AS delivery_status,
       MAX(review_score)        AS review_score
FROM v_sales
GROUP BY order_id;

-- 6.4 View validation
-- Output 1: 1 row (sales_rows, revenue). Record the revenue; it must match Power BI later.
SELECT COUNT(*)              AS sales_rows,
       ROUND(SUM(price), 2)  AS revenue
FROM v_sales;

-- Output 2: 1 row (order_rows). Expected: 96,203 for this dataset.
SELECT COUNT(*) AS order_rows
FROM v_orders;

/* END OF SETUP. Next: run 02_analysis.sql */