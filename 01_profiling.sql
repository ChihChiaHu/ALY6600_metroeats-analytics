-- =====================================================================
-- ALY 6600, Final Project, Milestone 1
-- Justin (Chih Chia), Hu
-- 01_profiling.sql
-- Tool: MySQL Workbench
-- =====================================================================

USE metroeats;

-- =====================================================================
-- TABLE 1: orders  (one row per order line item)
-- =====================================================================

-- @q o1 | orders: row count, distinct orders and date range
SELECT COUNT(*)                 AS row_count,
       COUNT(DISTINCT order_id) AS distinct_orders,
       ROUND(COUNT(*) / COUNT(DISTINCT order_id), 2) AS avg_lines_per_order,
       MIN(order_datetime)      AS first_order,
       MAX(order_datetime)      AS last_order
FROM orders;

-- @q o2 | orders: column inventory
SELECT COLUMN_NAME, DATA_TYPE, COLUMN_TYPE
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'metroeats' AND TABLE_NAME = 'orders'
ORDER BY ORDINAL_POSITION;

-- @q o3 | orders: null count, null %, distinct count per column
SELECT 'order_id' AS column_name, SUM(order_id IS NULL) AS null_count,
       ROUND(100 * SUM(order_id IS NULL) / COUNT(*), 2) AS null_pct,
       COUNT(DISTINCT order_id) AS distinct_ci,
       COUNT(DISTINCT order_id) AS distinct_case_sensitive FROM orders
UNION ALL SELECT 'order_datetime', SUM(order_datetime IS NULL), ROUND(100*SUM(order_datetime IS NULL)/COUNT(*),2), COUNT(DISTINCT order_datetime), COUNT(DISTINCT order_datetime) FROM orders
UNION ALL SELECT 'customer_id', SUM(customer_id IS NULL), ROUND(100*SUM(customer_id IS NULL)/COUNT(*),2), COUNT(DISTINCT customer_id), COUNT(DISTINCT customer_id) FROM orders
UNION ALL SELECT 'customer_name', SUM(customer_name IS NULL), ROUND(100*SUM(customer_name IS NULL)/COUNT(*),2), COUNT(DISTINCT customer_name), COUNT(DISTINCT customer_name COLLATE utf8mb4_bin) FROM orders
UNION ALL SELECT 'customer_email', SUM(customer_email IS NULL), ROUND(100*SUM(customer_email IS NULL)/COUNT(*),2), COUNT(DISTINCT customer_email), COUNT(DISTINCT customer_email COLLATE utf8mb4_bin) FROM orders
UNION ALL SELECT 'customer_city', SUM(customer_city IS NULL), ROUND(100*SUM(customer_city IS NULL)/COUNT(*),2), COUNT(DISTINCT customer_city), COUNT(DISTINCT customer_city COLLATE utf8mb4_bin) FROM orders
UNION ALL SELECT 'customer_zip', SUM(customer_zip IS NULL), ROUND(100*SUM(customer_zip IS NULL)/COUNT(*),2), COUNT(DISTINCT customer_zip), COUNT(DISTINCT customer_zip) FROM orders
UNION ALL SELECT 'customer_state', SUM(customer_state IS NULL), ROUND(100*SUM(customer_state IS NULL)/COUNT(*),2), COUNT(DISTINCT customer_state), COUNT(DISTINCT customer_state COLLATE utf8mb4_bin) FROM orders
UNION ALL SELECT 'restaurant_id', SUM(restaurant_id IS NULL), ROUND(100*SUM(restaurant_id IS NULL)/COUNT(*),2), COUNT(DISTINCT restaurant_id), COUNT(DISTINCT restaurant_id) FROM orders
UNION ALL SELECT 'restaurant_name', SUM(restaurant_name IS NULL), ROUND(100*SUM(restaurant_name IS NULL)/COUNT(*),2), COUNT(DISTINCT restaurant_name), COUNT(DISTINCT restaurant_name COLLATE utf8mb4_bin) FROM orders
UNION ALL SELECT 'restaurant_cuisine', SUM(restaurant_cuisine IS NULL), ROUND(100*SUM(restaurant_cuisine IS NULL)/COUNT(*),2), COUNT(DISTINCT restaurant_cuisine), COUNT(DISTINCT restaurant_cuisine COLLATE utf8mb4_bin) FROM orders
UNION ALL SELECT 'driver_id', SUM(driver_id IS NULL), ROUND(100*SUM(driver_id IS NULL)/COUNT(*),2), COUNT(DISTINCT driver_id), COUNT(DISTINCT driver_id) FROM orders
UNION ALL SELECT 'item_id', SUM(item_id IS NULL), ROUND(100*SUM(item_id IS NULL)/COUNT(*),2), COUNT(DISTINCT item_id), COUNT(DISTINCT item_id) FROM orders
UNION ALL SELECT 'item_name', SUM(item_name IS NULL), ROUND(100*SUM(item_name IS NULL)/COUNT(*),2), COUNT(DISTINCT item_name), COUNT(DISTINCT item_name COLLATE utf8mb4_bin) FROM orders
UNION ALL SELECT 'item_category', SUM(item_category IS NULL), ROUND(100*SUM(item_category IS NULL)/COUNT(*),2), COUNT(DISTINCT item_category), COUNT(DISTINCT item_category COLLATE utf8mb4_bin) FROM orders
UNION ALL SELECT 'unit_price', SUM(unit_price IS NULL), ROUND(100*SUM(unit_price IS NULL)/COUNT(*),2), COUNT(DISTINCT unit_price), COUNT(DISTINCT unit_price) FROM orders
UNION ALL SELECT 'quantity', SUM(quantity IS NULL), ROUND(100*SUM(quantity IS NULL)/COUNT(*),2), COUNT(DISTINCT quantity), COUNT(DISTINCT quantity) FROM orders
UNION ALL SELECT 'line_total', SUM(line_total IS NULL), ROUND(100*SUM(line_total IS NULL)/COUNT(*),2), COUNT(DISTINCT line_total), COUNT(DISTINCT line_total) FROM orders
UNION ALL SELECT 'discount', SUM(discount IS NULL), ROUND(100*SUM(discount IS NULL)/COUNT(*),2), COUNT(DISTINCT discount), COUNT(DISTINCT discount) FROM orders
UNION ALL SELECT 'tip', SUM(tip IS NULL), ROUND(100*SUM(tip IS NULL)/COUNT(*),2), COUNT(DISTINCT tip), COUNT(DISTINCT tip) FROM orders
UNION ALL SELECT 'payment_method', SUM(payment_method IS NULL), ROUND(100*SUM(payment_method IS NULL)/COUNT(*),2), COUNT(DISTINCT payment_method), COUNT(DISTINCT payment_method COLLATE utf8mb4_bin) FROM orders
UNION ALL SELECT 'order_status', SUM(order_status IS NULL), ROUND(100*SUM(order_status IS NULL)/COUNT(*),2), COUNT(DISTINCT order_status), COUNT(DISTINCT order_status COLLATE utf8mb4_bin) FROM orders;

-- @q o4 | orders: top values of order_status (raw casing)
SELECT order_status COLLATE utf8mb4_bin AS order_status_raw,
       COUNT(*) AS line_count,
       ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM orders), 2) AS pct
FROM orders
GROUP BY order_status_raw
ORDER BY line_count DESC
LIMIT 10;

-- @q o5 | orders: top values of payment_method (raw casing)
SELECT payment_method COLLATE utf8mb4_bin AS payment_method_raw,
       COUNT(*) AS line_count,
       ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM orders), 2) AS pct
FROM orders
GROUP BY payment_method_raw
ORDER BY line_count DESC
LIMIT 10;

-- @q o6 | orders: top values of item_category (raw casing)
SELECT item_category COLLATE utf8mb4_bin AS item_category_raw,
       COUNT(*) AS line_count,
       ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM orders), 2) AS pct
FROM orders
GROUP BY item_category_raw
ORDER BY line_count DESC
LIMIT 10;

-- @q o7 | orders: item_category after standardizing casing
SELECT CONCAT(UPPER(LEFT(item_category,1)), LOWER(SUBSTRING(item_category,2))) AS item_category_clean,
       COUNT(*) AS line_count,
       COUNT(DISTINCT item_category COLLATE utf8mb4_bin) AS raw_spellings
FROM orders
GROUP BY item_category_clean
ORDER BY line_count DESC;

-- @q o8 | orders: top values of restaurant_cuisine
SELECT restaurant_cuisine, COUNT(*) AS line_count,
       COUNT(DISTINCT order_id) AS order_count
FROM orders
GROUP BY restaurant_cuisine
ORDER BY line_count DESC
LIMIT 10;

-- @q o9 | orders: top 10 restaurants by number of orders
SELECT restaurant_id, restaurant_name, COUNT(DISTINCT order_id) AS order_count
FROM orders
GROUP BY restaurant_id, restaurant_name
ORDER BY order_count DESC
LIMIT 10;

-- @q o10 | orders: top values of customer_city and customer_state
SELECT customer_city, customer_state, COUNT(*) AS line_count,
       COUNT(DISTINCT customer_id) AS customers
FROM orders
GROUP BY customer_city, customer_state
ORDER BY line_count DESC
LIMIT 10;

-- @q o11 | orders: distribution of quantity and discount
SELECT 'quantity' AS column_name, CAST(quantity AS CHAR) AS value, COUNT(*) AS line_count
FROM orders GROUP BY quantity
UNION ALL
SELECT 'discount', COALESCE(CAST(discount AS CHAR), 'NULL'), COUNT(*)
FROM orders GROUP BY discount
ORDER BY column_name, line_count DESC;

-- @q o12 | orders: numeric ranges
SELECT 'unit_price' AS column_name, MIN(unit_price) AS min_val, MAX(unit_price) AS max_val, ROUND(AVG(unit_price),2) AS avg_val FROM orders
UNION ALL SELECT 'quantity',   MIN(quantity),   MAX(quantity),   ROUND(AVG(quantity),2)   FROM orders
UNION ALL SELECT 'line_total', MIN(line_total), MAX(line_total), ROUND(AVG(line_total),2) FROM orders
UNION ALL SELECT 'discount',   MIN(discount),   MAX(discount),   ROUND(AVG(discount),2)   FROM orders
UNION ALL SELECT 'tip',        MIN(tip),        MAX(tip),        ROUND(AVG(tip),2)        FROM orders;

-- @q o13 | orders: quality check, quantity = 99 outliers and their share of revenue
SELECT SUM(quantity = 99) AS lines_qty_99,
       ROUND(100 * SUM(quantity = 99) / COUNT(*), 2) AS pct_of_lines,
       SUM(CASE WHEN quantity = 99 THEN line_total ELSE 0 END) AS revenue_qty_99,
       SUM(line_total) AS total_revenue,
       ROUND(100 * SUM(CASE WHEN quantity = 99 THEN line_total ELSE 0 END) / SUM(line_total), 1) AS pct_of_revenue,
       ROUND(AVG(CASE WHEN quantity <> 99 THEN line_total END), 2) AS avg_line_total_without_99
FROM orders;

-- @q o14 | orders: quality check, tip is repeated on every line of an order
SELECT COUNT(*) AS orders_with_conflicting_tip
FROM (SELECT order_id FROM orders GROUP BY order_id HAVING COUNT(DISTINCT tip) > 1) t;

-- @q o15 | orders: quality check, effect of summing tip at line level
SELECT (SELECT SUM(tip) FROM orders) AS tip_sum_line_level,
       (SELECT SUM(tip) FROM (SELECT DISTINCT order_id, tip FROM orders) t) AS tip_sum_order_level,
       (SELECT SUM(tip = 0) FROM orders) AS lines_tip_zero,
       (SELECT COUNT(*) FROM (SELECT DISTINCT order_id FROM orders WHERE tip IS NULL) t) AS orders_tip_null,
       (SELECT ROUND(AVG(tip),2) FROM orders) AS avg_tip_ignore_null,
       (SELECT ROUND(AVG(COALESCE(tip,0)),2) FROM orders) AS avg_tip_null_as_zero;

-- @q o16 | orders: quality check, cancelled orders that still have a tip
SELECT LOWER(order_status) AS status_clean,
       COUNT(*) AS orders,
       SUM(tip > 0) AS orders_with_tip,
       SUM(tip) AS total_tip
FROM (SELECT DISTINCT order_id, order_status, tip FROM orders) t
GROUP BY status_clean;

-- @q o17 | orders: quality check, (order_id, item_id) is not unique
SELECT o.order_id, o.item_id, o.item_category, o.quantity, o.line_total, o.discount
FROM orders o
JOIN (SELECT order_id, item_id FROM orders
      GROUP BY order_id, item_id HAVING COUNT(*) > 1) d
  ON o.order_id = d.order_id AND o.item_id = d.item_id
ORDER BY o.order_id, o.item_id
LIMIT 6;

-- @q o18 | orders: count of repeated (order_id, item_id) pairs
SELECT COUNT(*) AS repeated_pairs
FROM (SELECT order_id, item_id FROM orders
      GROUP BY order_id, item_id HAVING COUNT(*) > 1) t;

-- @q o19 | orders: quality check, line_total = unit_price * quantity
SELECT SUM(ROUND(unit_price * quantity, 2) <> line_total) AS mismatched_lines
FROM orders;

-- @q o20 | orders: quality check, restaurant on the order vs restaurant that owns the item in menu_items
SELECT COUNT(*) AS lines_checked,
       SUM(o.restaurant_id <> m.restaurant_id) AS lines_item_from_other_restaurant,
       ROUND(100 * SUM(o.restaurant_id <> m.restaurant_id) / COUNT(*), 1) AS pct
FROM orders o
JOIN menu_items m ON o.item_id = m.item_id;

-- @q o21 | orders: quality check, orders placed before the customer signed up / before driver was hired
SELECT
  (SELECT COUNT(*) FROM orders o JOIN customers c ON o.customer_id = c.customer_id
    WHERE DATE(o.order_datetime) < c.signup_date) AS lines_before_signup,
  (SELECT COUNT(DISTINCT o.customer_id) FROM orders o JOIN customers c ON o.customer_id = c.customer_id
    WHERE DATE(o.order_datetime) < c.signup_date) AS customers_affected,
  (SELECT COUNT(*) FROM orders o JOIN drivers d ON o.driver_id = d.driver_id
    WHERE DATE(o.order_datetime) < d.hire_date) AS lines_before_driver_hire;

-- @q o22 | orders: quality check, one customer with two different cities
SELECT customer_id, customer_city, customer_zip, COUNT(*) AS line_count
FROM orders
WHERE customer_id IN (SELECT customer_id FROM orders
                      GROUP BY customer_id
                      HAVING COUNT(DISTINCT customer_city) > 1)
GROUP BY customer_id, customer_city, customer_zip;

-- =====================================================================
-- TABLE 2: customers  (one row per customer)
-- =====================================================================

-- @q c1 | customers: row count and duplicate key check
SELECT COUNT(*) AS row_count,
       COUNT(DISTINCT customer_id) AS distinct_customer_id,
       MIN(signup_date) AS first_signup,
       MAX(signup_date) AS last_signup
FROM customers;

-- @q c2 | customers: column inventory
SELECT COLUMN_NAME, DATA_TYPE, COLUMN_TYPE
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'metroeats' AND TABLE_NAME = 'customers'
ORDER BY ORDINAL_POSITION;

-- @q c3 | customers: null count, null %, distinct count per column
SELECT 'customer_id' AS column_name, SUM(customer_id IS NULL) AS null_count, ROUND(100*SUM(customer_id IS NULL)/COUNT(*),2) AS null_pct, COUNT(DISTINCT customer_id) AS distinct_count FROM customers
UNION ALL SELECT 'first_name',   SUM(first_name IS NULL),   ROUND(100*SUM(first_name IS NULL)/COUNT(*),2),   COUNT(DISTINCT first_name)   FROM customers
UNION ALL SELECT 'last_name',    SUM(last_name IS NULL),    ROUND(100*SUM(last_name IS NULL)/COUNT(*),2),    COUNT(DISTINCT last_name)    FROM customers
UNION ALL SELECT 'email',        SUM(email IS NULL),        ROUND(100*SUM(email IS NULL)/COUNT(*),2),        COUNT(DISTINCT email)        FROM customers
UNION ALL SELECT 'phone',        SUM(phone IS NULL),        ROUND(100*SUM(phone IS NULL)/COUNT(*),2),        COUNT(DISTINCT phone)        FROM customers
UNION ALL SELECT 'zip',          SUM(zip IS NULL),          ROUND(100*SUM(zip IS NULL)/COUNT(*),2),          COUNT(DISTINCT zip)          FROM customers
UNION ALL SELECT 'city',         SUM(city IS NULL),         ROUND(100*SUM(city IS NULL)/COUNT(*),2),         COUNT(DISTINCT city)         FROM customers
UNION ALL SELECT 'state',        SUM(state IS NULL),        ROUND(100*SUM(state IS NULL)/COUNT(*),2),        COUNT(DISTINCT state)        FROM customers
UNION ALL SELECT 'loyalty_tier', SUM(loyalty_tier IS NULL), ROUND(100*SUM(loyalty_tier IS NULL)/COUNT(*),2), COUNT(DISTINCT loyalty_tier) FROM customers
UNION ALL SELECT 'signup_date',  SUM(signup_date IS NULL),  ROUND(100*SUM(signup_date IS NULL)/COUNT(*),2),  COUNT(DISTINCT signup_date)  FROM customers;

-- @q c4 | customers: distribution of loyalty_tier
SELECT loyalty_tier, COUNT(*) AS customers,
       ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM customers), 1) AS pct
FROM customers
GROUP BY loyalty_tier
ORDER BY customers DESC;

-- @q c5 | customers: top 10 city / zip / state combinations
SELECT city, zip, state, COUNT(*) AS customers
FROM customers
GROUP BY city, zip, state
ORDER BY customers DESC
LIMIT 10;

-- @q c6 | customers: signup_date range and signups by year
SELECT YEAR(signup_date) AS signup_year, COUNT(*) AS customers
FROM customers
GROUP BY signup_year
ORDER BY signup_year;

-- @q c7 | customers: quality check, contact info coverage and format
SELECT SUM(email IS NULL AND phone IS NULL) AS no_email_no_phone,
       SUM(email IS NULL) AS no_email,
       SUM(phone IS NULL) AS no_phone,
       SUM(email IS NOT NULL AND email NOT LIKE '%_@_%._%') AS bad_email_format,
       SUM(phone IS NOT NULL AND phone NOT REGEXP '^\\([0-9]{3}\\) [0-9]{3}-[0-9]{4}$') AS bad_phone_format
FROM customers;

-- @q c8 | customers: quality check, same first and last name on different customer_id
SELECT first_name, last_name, COUNT(*) AS customer_ids,
       GROUP_CONCAT(customer_id ORDER BY customer_id) AS ids,
       GROUP_CONCAT(city ORDER BY customer_id) AS cities
FROM customers
GROUP BY first_name, last_name
HAVING COUNT(*) > 1
ORDER BY customer_ids DESC, first_name
LIMIT 10;

-- @q c9 | customers: count of repeated name pairs
SELECT COUNT(*) AS repeated_name_pairs, SUM(n) AS customers_involved
FROM (SELECT COUNT(*) AS n FROM customers
      GROUP BY first_name, last_name HAVING COUNT(*) > 1) t;

-- =====================================================================
-- TABLE 3: restaurants  (one row per restaurant)
-- =====================================================================

-- @q r1 | restaurants: row count
SELECT COUNT(*) AS row_count, COUNT(DISTINCT restaurant_id) AS distinct_restaurant_id
FROM restaurants;

-- @q r2 | restaurants: column inventory
SELECT COLUMN_NAME, DATA_TYPE, COLUMN_TYPE
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'metroeats' AND TABLE_NAME = 'restaurants'
ORDER BY ORDINAL_POSITION;

-- @q r3 | restaurants: null count, null %, distinct count per column
SELECT 'restaurant_id' AS column_name, SUM(restaurant_id IS NULL) AS null_count, ROUND(100*SUM(restaurant_id IS NULL)/COUNT(*),2) AS null_pct, COUNT(DISTINCT restaurant_id) AS distinct_ci, COUNT(DISTINCT restaurant_id) AS distinct_case_sensitive FROM restaurants
UNION ALL SELECT 'restaurant_name', SUM(restaurant_name IS NULL), ROUND(100*SUM(restaurant_name IS NULL)/COUNT(*),2), COUNT(DISTINCT restaurant_name), COUNT(DISTINCT restaurant_name COLLATE utf8mb4_bin) FROM restaurants
UNION ALL SELECT 'cuisine', SUM(cuisine IS NULL), ROUND(100*SUM(cuisine IS NULL)/COUNT(*),2), COUNT(DISTINCT cuisine), COUNT(DISTINCT cuisine COLLATE utf8mb4_bin) FROM restaurants
UNION ALL SELECT 'zip', SUM(zip IS NULL), ROUND(100*SUM(zip IS NULL)/COUNT(*),2), COUNT(DISTINCT zip), COUNT(DISTINCT zip) FROM restaurants
UNION ALL SELECT 'city', SUM(city IS NULL), ROUND(100*SUM(city IS NULL)/COUNT(*),2), COUNT(DISTINCT city), COUNT(DISTINCT city COLLATE utf8mb4_bin) FROM restaurants
UNION ALL SELECT 'state', SUM(state IS NULL), ROUND(100*SUM(state IS NULL)/COUNT(*),2), COUNT(DISTINCT state), COUNT(DISTINCT state) FROM restaurants
UNION ALL SELECT 'commission_rate', SUM(commission_rate IS NULL), ROUND(100*SUM(commission_rate IS NULL)/COUNT(*),2), COUNT(DISTINCT commission_rate), COUNT(DISTINCT commission_rate) FROM restaurants
UNION ALL SELECT 'is_active', SUM(is_active IS NULL), ROUND(100*SUM(is_active IS NULL)/COUNT(*),2), COUNT(DISTINCT is_active), COUNT(DISTINCT is_active) FROM restaurants;

-- @q r4 | restaurants: distribution of cuisine (raw casing)
SELECT cuisine COLLATE utf8mb4_bin AS cuisine_raw, COUNT(*) AS restaurants
FROM restaurants
GROUP BY cuisine_raw
ORDER BY restaurants DESC, cuisine_raw
LIMIT 10;

-- @q r5 | restaurants: distribution of city, commission_rate and is_active
SELECT 'city' AS column_name, city AS value, COUNT(*) AS restaurants FROM restaurants GROUP BY city
UNION ALL SELECT 'commission_rate', CAST(commission_rate AS CHAR), COUNT(*) FROM restaurants GROUP BY commission_rate
UNION ALL SELECT 'is_active', CAST(is_active AS CHAR), COUNT(*) FROM restaurants GROUP BY is_active
ORDER BY column_name, restaurants DESC;

-- @q r6 | restaurants: numeric range of commission_rate
SELECT MIN(commission_rate) AS min_rate, MAX(commission_rate) AS max_rate,
       ROUND(AVG(commission_rate), 3) AS avg_rate
FROM restaurants;

-- @q r7 | restaurants: quality check, near-duplicate names after trimming, lowercasing and removing branch number
SELECT LOWER(TRIM(SUBSTRING_INDEX(restaurant_name, ' #', 1))) AS brand_clean,
       COUNT(*) AS rows_found,
       GROUP_CONCAT(CONCAT(restaurant_id, ':[', restaurant_name, ']') ORDER BY restaurant_id SEPARATOR '  ') AS id_and_raw_name
FROM restaurants
WHERE LOWER(TRIM(restaurant_name)) IN ('nonna''s kitchen', 'sakura house')
GROUP BY brand_clean;

-- @q r8 | restaurants: quality check, trailing spaces / non-standard casing
SELECT restaurant_id, CONCAT('[', restaurant_name, ']') AS name_with_brackets,
       cuisine, city,
       CHAR_LENGTH(restaurant_name) - CHAR_LENGTH(TRIM(restaurant_name)) AS extra_spaces
FROM restaurants
WHERE restaurant_name <> TRIM(restaurant_name)
   OR restaurant_name COLLATE utf8mb4_bin = UPPER(restaurant_name)
   OR restaurant_name COLLATE utf8mb4_bin = LOWER(restaurant_name)
   OR cuisine COLLATE utf8mb4_bin = LOWER(cuisine);

-- @q r9 | restaurants: quality check, restaurants that never appear in orders
SELECT r.restaurant_id, r.restaurant_name, r.is_active
FROM restaurants r
LEFT JOIN (SELECT DISTINCT restaurant_id FROM orders) o
  ON r.restaurant_id = o.restaurant_id
WHERE o.restaurant_id IS NULL;

-- @q r10 | restaurants: quality check, inactive restaurants that still have orders
SELECT r.is_active, COUNT(DISTINCT r.restaurant_id) AS restaurants,
       COUNT(DISTINCT o.order_id) AS orders, MAX(o.order_datetime) AS latest_order
FROM restaurants r
JOIN orders o ON r.restaurant_id = o.restaurant_id
GROUP BY r.is_active;

-- =====================================================================
-- TABLE 4: menu_items  (one row per menu item)
-- =====================================================================

-- @q m1 | menu_items: row count
SELECT COUNT(*) AS row_count, COUNT(DISTINCT item_id) AS distinct_item_id,
       COUNT(DISTINCT restaurant_id) AS restaurants_with_items
FROM menu_items;

-- @q m2 | menu_items: column inventory
SELECT COLUMN_NAME, DATA_TYPE, COLUMN_TYPE
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'metroeats' AND TABLE_NAME = 'menu_items'
ORDER BY ORDINAL_POSITION;

-- @q m3 | menu_items: null count, null %, distinct count per column
SELECT 'item_id' AS column_name, SUM(item_id IS NULL) AS null_count, ROUND(100*SUM(item_id IS NULL)/COUNT(*),2) AS null_pct, COUNT(DISTINCT item_id) AS distinct_count FROM menu_items
UNION ALL SELECT 'restaurant_id', SUM(restaurant_id IS NULL), ROUND(100*SUM(restaurant_id IS NULL)/COUNT(*),2), COUNT(DISTINCT restaurant_id) FROM menu_items
UNION ALL SELECT 'item_name',     SUM(item_name IS NULL),     ROUND(100*SUM(item_name IS NULL)/COUNT(*),2),     COUNT(DISTINCT item_name)     FROM menu_items
UNION ALL SELECT 'item_category', SUM(item_category IS NULL), ROUND(100*SUM(item_category IS NULL)/COUNT(*),2), COUNT(DISTINCT item_category COLLATE utf8mb4_bin) FROM menu_items
UNION ALL SELECT 'base_price',    SUM(base_price IS NULL),    ROUND(100*SUM(base_price IS NULL)/COUNT(*),2),    COUNT(DISTINCT base_price)    FROM menu_items;

-- @q m4 | menu_items: distribution of item_category
SELECT item_category COLLATE utf8mb4_bin AS item_category_raw, COUNT(*) AS items,
       ROUND(AVG(base_price), 2) AS avg_price
FROM menu_items
GROUP BY item_category_raw
ORDER BY items DESC;

-- @q m5 | menu_items: top 10 restaurants by number of menu items
SELECT restaurant_id, COUNT(*) AS items
FROM menu_items
GROUP BY restaurant_id
ORDER BY items DESC, restaurant_id
LIMIT 10;

-- @q m6 | menu_items: numeric range of base_price
SELECT MIN(base_price) AS min_price, MAX(base_price) AS max_price,
       ROUND(AVG(base_price), 2) AS avg_price
FROM menu_items;

-- @q m7 | menu_items: quality check, restaurants with no menu items and menu items pointing to no restaurant
SELECT
  (SELECT COUNT(*) FROM restaurants r
    WHERE NOT EXISTS (SELECT 1 FROM menu_items m WHERE m.restaurant_id = r.restaurant_id)) AS restaurants_without_items,
  (SELECT COUNT(*) FROM menu_items m
    WHERE NOT EXISTS (SELECT 1 FROM restaurants r WHERE r.restaurant_id = m.restaurant_id)) AS orphan_items;

-- @q m8 | menu_items: quality check, item_category / item_name are generic
SELECT item_name, item_category, base_price
FROM menu_items
ORDER BY item_id
LIMIT 5;

-- @q m9 | menu_items: quality check, orders price vs base_price and category casing vs orders
SELECT SUM(o.unit_price <> m.base_price) AS price_mismatch_lines,
       SUM(o.item_category COLLATE utf8mb4_bin <> m.item_category) AS category_casing_mismatch_lines,
       SUM(LOWER(o.item_category) <> LOWER(m.item_category)) AS category_real_mismatch_lines
FROM orders o
JOIN menu_items m ON o.item_id = m.item_id;

-- =====================================================================
-- TABLE 5: drivers  (one row per driver)
-- =====================================================================

-- @q d1 | drivers: row count
SELECT COUNT(*) AS row_count, COUNT(DISTINCT driver_id) AS distinct_driver_id,
       MIN(hire_date) AS first_hire, MAX(hire_date) AS last_hire
FROM drivers;

-- @q d2 | drivers: column inventory
SELECT COLUMN_NAME, DATA_TYPE, COLUMN_TYPE
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'metroeats' AND TABLE_NAME = 'drivers'
ORDER BY ORDINAL_POSITION;

-- @q d3 | drivers: null count, null %, distinct count per column
SELECT 'driver_id' AS column_name, SUM(driver_id IS NULL) AS null_count, ROUND(100*SUM(driver_id IS NULL)/COUNT(*),2) AS null_pct, COUNT(DISTINCT driver_id) AS distinct_count FROM drivers
UNION ALL SELECT 'driver_name',  SUM(driver_name IS NULL),  ROUND(100*SUM(driver_name IS NULL)/COUNT(*),2),  COUNT(DISTINCT driver_name)  FROM drivers
UNION ALL SELECT 'vehicle_type', SUM(vehicle_type IS NULL), ROUND(100*SUM(vehicle_type IS NULL)/COUNT(*),2), COUNT(DISTINCT vehicle_type) FROM drivers
UNION ALL SELECT 'region',       SUM(region IS NULL),       ROUND(100*SUM(region IS NULL)/COUNT(*),2),       COUNT(DISTINCT region)       FROM drivers
UNION ALL SELECT 'hire_date',    SUM(hire_date IS NULL),    ROUND(100*SUM(hire_date IS NULL)/COUNT(*),2),    COUNT(DISTINCT hire_date)    FROM drivers
UNION ALL SELECT 'status',       SUM(status IS NULL),       ROUND(100*SUM(status IS NULL)/COUNT(*),2),       COUNT(DISTINCT status)       FROM drivers;

-- @q d4 | drivers: distribution of vehicle_type, region and status
SELECT 'vehicle_type' AS column_name, vehicle_type AS value, COUNT(*) AS drivers FROM drivers GROUP BY vehicle_type
UNION ALL SELECT 'region', region, COUNT(*) FROM drivers GROUP BY region
UNION ALL SELECT 'status', status, COUNT(*) FROM drivers GROUP BY status
ORDER BY column_name, drivers DESC;

-- @q d5 | drivers: hire_date by year
SELECT YEAR(hire_date) AS hire_year, COUNT(*) AS drivers
FROM drivers
GROUP BY hire_year
ORDER BY hire_year;

-- @q d6 | drivers: quality check, inactive drivers still assigned to orders
SELECT d.status, COUNT(DISTINCT d.driver_id) AS drivers,
       COUNT(DISTINCT o.order_id) AS orders,
       MAX(o.order_datetime) AS latest_order
FROM drivers d
JOIN orders o ON d.driver_id = o.driver_id
GROUP BY d.status;

-- @q d7 | drivers: quality check, region has no link to customer or restaurant geography
SELECT d.region, COUNT(DISTINCT o.order_id) AS orders,
       COUNT(DISTINCT o.customer_city) AS customer_cities_served
FROM drivers d
JOIN orders o ON d.driver_id = o.driver_id
GROUP BY d.region
ORDER BY orders DESC;

-- =====================================================================
-- Extra check on orders (added after reviewing results)
-- =====================================================================

-- @q o23 | orders: quality check, orders spread almost evenly across all 24 hours
SELECT MIN(n) AS fewest_orders_in_an_hour,
       MAX(n) AS most_orders_in_an_hour,
       SUM(CASE WHEN hr BETWEEN 0 AND 5 THEN n ELSE 0 END) AS orders_midnight_to_6am,
       ROUND(100 * SUM(CASE WHEN hr BETWEEN 0 AND 5 THEN n ELSE 0 END) / SUM(n), 1) AS pct_midnight_to_6am
FROM (SELECT HOUR(order_datetime) AS hr, COUNT(DISTINCT order_id) AS n
      FROM orders GROUP BY hr) t;
