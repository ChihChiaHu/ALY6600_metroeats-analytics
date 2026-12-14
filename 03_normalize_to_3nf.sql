-- =====================================================================
-- ALY 6600, Final Project, Milestone 1
-- Justin (Chih Chia), Hu
-- 03_normalize_to_3nf.sql
-- Tool: MySQL Workbench
-- =====================================================================

DROP DATABASE IF EXISTS metroeats_3nf;
CREATE DATABASE metroeats_3nf CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE metroeats_3nf;

-- =====================================================================
-- STEP 1: FIRST NORMAL FORM (1NF)
-- Problems in the raw table:
--   * no primary key: (order_id, item_id) repeats 23 times, so a line
--     cannot be identified. I add line_number and use
--     (order_id, line_number) as the primary key.
--   * customer_name is not atomic (first + last in one field). I split
--     it into customer_first_name and customer_last_name.
--   * the same value is stored with different casing
--     (Delivered / delivered / DELIVERED). I standardize casing so each
--     value is stored one way. This is cleaning, needed so that the
--     functional dependencies hold before I split the table.
--   * zip 78704 is stored once as 'Round Rock' and 17 times as
--     'Austin' for the same customer and order. I keep the city used
--     on the majority of rows for that zip.
-- =====================================================================

CREATE TABLE nf1_order_lines (
    order_id            INT          NOT NULL,
    line_number         TINYINT      NOT NULL,
    order_datetime      DATETIME     NOT NULL,
    customer_id         INT          NOT NULL,
    customer_first_name VARCHAR(50)  NOT NULL,
    customer_last_name  VARCHAR(50)  NOT NULL,
    customer_email      VARCHAR(100) NULL,
    customer_city       VARCHAR(50)  NOT NULL,
    customer_zip        VARCHAR(5)   NOT NULL,
    customer_state      CHAR(2)      NOT NULL,
    restaurant_id       INT          NOT NULL,
    restaurant_name     VARCHAR(100) NOT NULL,
    restaurant_cuisine  VARCHAR(30)  NOT NULL,
    driver_id           INT          NOT NULL,
    item_id             INT          NOT NULL,
    item_name           VARCHAR(50)  NOT NULL,
    item_category       VARCHAR(30)  NOT NULL,
    unit_price          DECIMAL(6,2) NOT NULL,
    quantity            INT          NOT NULL,
    line_total          DECIMAL(8,2) NOT NULL,
    discount            INT          NULL,
    tip                 DECIMAL(6,2) NULL,
    payment_method      VARCHAR(20)  NOT NULL,
    order_status        VARCHAR(20)  NOT NULL,
    PRIMARY KEY (order_id, line_number)
);

INSERT INTO nf1_order_lines
SELECT o.order_id,
       ROW_NUMBER() OVER (PARTITION BY o.order_id
                          ORDER BY o.item_id, o.quantity, o.discount) AS line_number,
       o.order_datetime,
       o.customer_id,
       SUBSTRING_INDEX(o.customer_name, ' ', 1)  AS customer_first_name,
       SUBSTRING_INDEX(o.customer_name, ' ', -1) AS customer_last_name,
       o.customer_email,
       z.majority_city AS customer_city,
       o.customer_zip,
       o.customer_state,
       o.restaurant_id,
       TRIM(o.restaurant_name),
       o.restaurant_cuisine,
       o.driver_id,
       o.item_id,
       o.item_name,
       CONCAT(UPPER(LEFT(o.item_category, 1)), LOWER(SUBSTRING(o.item_category, 2))) AS item_category,
       o.unit_price,
       o.quantity,
       o.line_total,
       o.discount,
       o.tip,
       CASE LOWER(o.payment_method)
            WHEN 'card'      THEN 'Card'
            WHEN 'paypal'    THEN 'PayPal'
            WHEN 'apple_pay' THEN 'Apple Pay'
       END AS payment_method,
       CONCAT(UPPER(LEFT(o.order_status, 1)), LOWER(SUBSTRING(o.order_status, 2))) AS order_status
FROM metroeats.orders o
JOIN (   -- majority city per zip
      SELECT customer_zip, customer_city AS majority_city
      FROM (SELECT customer_zip, customer_city,
                   ROW_NUMBER() OVER (PARTITION BY customer_zip
                                      ORDER BY COUNT(*) DESC) AS rn
            FROM metroeats.orders
            GROUP BY customer_zip, customer_city) ranked
      WHERE rn = 1
     ) z ON o.customer_zip = z.customer_zip;

-- @q n1 | 1NF result: row count, primary key is unique, casing standardized
SELECT COUNT(*) AS row_count,
       COUNT(DISTINCT order_id, line_number) AS distinct_pk,
       COUNT(DISTINCT order_status COLLATE utf8mb4_bin) AS status_values,
       COUNT(DISTINCT payment_method COLLATE utf8mb4_bin) AS payment_values,
       COUNT(DISTINCT item_category COLLATE utf8mb4_bin) AS category_values,
       SUM(customer_city = 'Round Rock') AS round_rock_rows
FROM nf1_order_lines;

-- =====================================================================
-- STEP 2: SECOND NORMAL FORM (2NF)
-- Key = (order_id, line_number). Partial dependency resolved:
--   order_id -> order_datetime, customer_id, customer_first_name,
--               customer_last_name, customer_email, customer_city,
--               customer_zip, customer_state, restaurant_id,
--               restaurant_name, restaurant_cuisine, driver_id, tip,
--               payment_method, order_status
-- These depend on only part of the key, so they move to an order
-- header table. Attributes that need the full key stay on the line.
-- =====================================================================

CREATE TABLE nf2_orders (
    order_id            INT          NOT NULL PRIMARY KEY,
    order_datetime      DATETIME     NOT NULL,
    customer_id         INT          NOT NULL,
    customer_first_name VARCHAR(50)  NOT NULL,
    customer_last_name  VARCHAR(50)  NOT NULL,
    customer_email      VARCHAR(100) NULL,
    customer_city       VARCHAR(50)  NOT NULL,
    customer_zip        VARCHAR(5)   NOT NULL,
    customer_state      CHAR(2)      NOT NULL,
    restaurant_id       INT          NOT NULL,
    restaurant_name     VARCHAR(100) NOT NULL,
    restaurant_cuisine  VARCHAR(30)  NOT NULL,
    driver_id           INT          NOT NULL,
    tip                 DECIMAL(6,2) NULL,
    payment_method      VARCHAR(20)  NOT NULL,
    order_status        VARCHAR(20)  NOT NULL
);

-- DISTINCT works because every column below has one value per order_id
-- (checked in 01_profiling.sql, query o14, and the 1NF cleaning above).
INSERT INTO nf2_orders
SELECT DISTINCT order_id, order_datetime, customer_id, customer_first_name,
       customer_last_name, customer_email, customer_city, customer_zip,
       customer_state, restaurant_id, restaurant_name, restaurant_cuisine,
       driver_id, tip, payment_method, order_status
FROM nf1_order_lines;

CREATE TABLE nf2_order_lines (
    order_id      INT          NOT NULL,
    line_number   TINYINT      NOT NULL,
    item_id       INT          NOT NULL,
    item_name     VARCHAR(50)  NOT NULL,
    item_category VARCHAR(30)  NOT NULL,
    unit_price    DECIMAL(6,2) NOT NULL,
    quantity      INT          NOT NULL,
    line_total    DECIMAL(8,2) NOT NULL,
    discount      INT          NULL,
    PRIMARY KEY (order_id, line_number),
    FOREIGN KEY (order_id) REFERENCES nf2_orders (order_id)
);

INSERT INTO nf2_order_lines
SELECT order_id, line_number, item_id, item_name, item_category,
       unit_price, quantity, line_total, discount
FROM nf1_order_lines;

-- @q n2 | 2NF result: row counts of the two tables
SELECT 'nf2_orders' AS table_name, COUNT(*) AS row_count FROM nf2_orders
UNION ALL
SELECT 'nf2_order_lines', COUNT(*) FROM nf2_order_lines;

-- =====================================================================
-- STEP 3: THIRD NORMAL FORM (3NF)
-- Transitive dependencies resolved:
--   nf2_orders:      order_id -> customer_id -> customer_first_name,
--                    customer_last_name, customer_email, customer_zip
--                    order_id -> customer_id -> customer_zip ->
--                    customer_city, customer_state
--                    order_id -> restaurant_id -> restaurant_name,
--                    restaurant_cuisine
--   nf2_order_lines: (order_id, line_number) -> item_id -> item_name,
--                    item_category, unit_price
--                    (order_id, line_number) -> unit_price, quantity ->
--                    line_total   (derived, removed and calculated in a view)
-- =====================================================================

CREATE TABLE zip_codes (
    zip   VARCHAR(5)  NOT NULL PRIMARY KEY,
    city  VARCHAR(50) NOT NULL,
    state CHAR(2)     NOT NULL
);

CREATE TABLE customers (
    customer_id INT          NOT NULL PRIMARY KEY,
    first_name  VARCHAR(50)  NOT NULL,
    last_name   VARCHAR(50)  NOT NULL,
    email       VARCHAR(100) NULL,
    zip         VARCHAR(5)   NOT NULL,
    FOREIGN KEY (zip) REFERENCES zip_codes (zip)
);

CREATE TABLE restaurants (
    restaurant_id   INT          NOT NULL PRIMARY KEY,
    restaurant_name VARCHAR(100) NOT NULL,
    cuisine         VARCHAR(30)  NOT NULL
);

CREATE TABLE drivers (
    driver_id    INT         NOT NULL PRIMARY KEY,
    driver_name  VARCHAR(50) NOT NULL,
    vehicle_type VARCHAR(20) NOT NULL,
    region       VARCHAR(20) NOT NULL,
    hire_date    DATE        NOT NULL,
    status       VARCHAR(10) NOT NULL
);

CREATE TABLE items (
    item_id       INT          NOT NULL PRIMARY KEY,
    item_name     VARCHAR(50)  NOT NULL,
    item_category VARCHAR(30)  NOT NULL,
    unit_price    DECIMAL(6,2) NOT NULL
);

CREATE TABLE orders (
    order_id       INT          NOT NULL PRIMARY KEY,
    order_datetime DATETIME     NOT NULL,
    customer_id    INT          NOT NULL,
    restaurant_id  INT          NOT NULL,
    driver_id      INT          NOT NULL,
    payment_method VARCHAR(20)  NOT NULL,
    order_status   VARCHAR(20)  NOT NULL,
    tip            DECIMAL(6,2) NULL,
    FOREIGN KEY (customer_id)   REFERENCES customers (customer_id),
    FOREIGN KEY (restaurant_id) REFERENCES restaurants (restaurant_id),
    FOREIGN KEY (driver_id)     REFERENCES drivers (driver_id)
);

CREATE TABLE order_lines (
    order_id    INT     NOT NULL,
    line_number TINYINT NOT NULL,
    item_id     INT     NOT NULL,
    quantity    INT     NOT NULL,
    discount    INT     NULL,
    PRIMARY KEY (order_id, line_number),
    FOREIGN KEY (order_id) REFERENCES orders (order_id),
    FOREIGN KEY (item_id)  REFERENCES items (item_id)
);

-- load (parents first, then children)
INSERT INTO zip_codes
SELECT DISTINCT customer_zip, customer_city, customer_state FROM nf2_orders;

INSERT INTO customers
SELECT DISTINCT customer_id, customer_first_name, customer_last_name,
       customer_email, customer_zip
FROM nf2_orders;

INSERT INTO restaurants
SELECT DISTINCT restaurant_id, restaurant_name, restaurant_cuisine
FROM nf2_orders;

-- driver attributes are not in the orders extract, so they come from
-- the drivers file (the orders table only carries driver_id)
INSERT INTO drivers
SELECT driver_id, driver_name, vehicle_type, region, hire_date, status
FROM metroeats.drivers;

INSERT INTO items
SELECT DISTINCT item_id, item_name, item_category, unit_price
FROM nf2_order_lines;

INSERT INTO orders
SELECT order_id, order_datetime, customer_id, restaurant_id, driver_id,
       payment_method, order_status, tip
FROM nf2_orders;

INSERT INTO order_lines
SELECT order_id, line_number, item_id, quantity, discount
FROM nf2_order_lines;

-- line_total is derived, so it is calculated instead of stored
CREATE VIEW v_order_lines AS
SELECT ol.order_id, ol.line_number, ol.item_id, i.unit_price, ol.quantity,
       i.unit_price * ol.quantity AS line_total, ol.discount
FROM order_lines ol
JOIN items i ON ol.item_id = i.item_id;

-- @q n3 | 3NF result: row count of every table
SELECT 'zip_codes' AS table_name, COUNT(*) AS row_count FROM zip_codes
UNION ALL SELECT 'customers',   COUNT(*) FROM customers
UNION ALL SELECT 'restaurants', COUNT(*) FROM restaurants
UNION ALL SELECT 'drivers',     COUNT(*) FROM drivers
UNION ALL SELECT 'items',       COUNT(*) FROM items
UNION ALL SELECT 'orders',      COUNT(*) FROM orders
UNION ALL SELECT 'order_lines', COUNT(*) FROM order_lines;

-- @q n4 | 3NF result: nothing was lost, revenue and lines match the raw table
SELECT (SELECT COUNT(*) FROM metroeats.orders)        AS raw_lines,
       (SELECT COUNT(*) FROM order_lines)             AS nf_lines,
       (SELECT SUM(line_total) FROM metroeats.orders) AS raw_revenue,
       (SELECT SUM(line_total) FROM v_order_lines)    AS nf_revenue;
