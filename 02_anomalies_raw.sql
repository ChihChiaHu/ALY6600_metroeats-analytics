-- =====================================================================
-- ALY 6600, Final Project, Milestone 1
-- Justin (Chih Chia), Hu
-- 02_anomalies_raw.sql
-- Tool: MySQL Workbench
-- =====================================================================

USE metroeats;

-- ---------------------------------------------------------------------
-- UPDATE ANOMALY (evidence already in the data)
-- ---------------------------------------------------------------------

-- @q a1 | Update anomaly evidence: one customer, two cities
SELECT customer_id,
       COUNT(DISTINCT customer_city) AS distinct_cities,
       GROUP_CONCAT(DISTINCT customer_city) AS cities
FROM orders
GROUP BY customer_id
HAVING COUNT(DISTINCT customer_city) > 1;

-- @q a2 | Update anomaly evidence: the conflicting rows for customer 5 (same order, different city)
SELECT order_id, customer_id, customer_name, customer_city, customer_zip, item_id
FROM orders
WHERE customer_id = 5 AND order_id = 100089;

-- @q a3 | Update anomaly evidence: the same zip maps to two cities
SELECT customer_zip, COUNT(DISTINCT customer_city) AS distinct_cities,
       GROUP_CONCAT(DISTINCT customer_city) AS cities
FROM orders
GROUP BY customer_zip
HAVING COUNT(DISTINCT customer_city) > 1;

-- @q a4 | Update anomaly evidence: every item_id is stored with 3 spellings of its category
SELECT COUNT(*) AS items_with_multiple_spellings
FROM (SELECT item_id FROM orders
      GROUP BY item_id
      HAVING COUNT(DISTINCT item_category COLLATE utf8mb4_bin) > 1) t;

-- @q a5 | Update anomaly evidence: example item 1
SELECT item_id, item_category COLLATE utf8mb4_bin AS item_category_raw, COUNT(*) AS line_count
FROM orders
WHERE item_id = 1
GROUP BY item_id, item_category_raw;

-- ---------------------------------------------------------------------
-- UPDATE ANOMALY (live demo)
-- Customer 13 changes email. A developer updates only the row of the
-- most recent order line. The table now holds two emails for one
-- customer and no way to tell which is correct.
-- ---------------------------------------------------------------------

-- @q a6 | Update anomaly demo: change email on one row only, then check
START TRANSACTION;
SELECT customer_id, customer_email, COUNT(*) AS line_count
FROM orders WHERE customer_id = 13
GROUP BY customer_id, customer_email;
UPDATE orders
SET customer_email = 'sean.ortiz.new@example.com'
WHERE customer_id = 13
ORDER BY order_datetime DESC
LIMIT 1;
SELECT customer_id, customer_email, COUNT(*) AS line_count
FROM orders WHERE customer_id = 13
GROUP BY customer_id, customer_email;
ROLLBACK;

-- ---------------------------------------------------------------------
-- INSERTION ANOMALY
-- Restaurants 41 and 42 exist in restaurants.csv but have no orders,
-- so they cannot appear in the orders table at all. To record a new
-- restaurant here I would have to invent an order, a customer and an
-- item.
-- ---------------------------------------------------------------------

-- @q a7 | Insertion anomaly evidence: restaurants that exist but cannot be stored in orders
SELECT r.restaurant_id, r.restaurant_name, r.cuisine
FROM restaurants r
WHERE r.restaurant_id NOT IN (SELECT DISTINCT restaurant_id FROM orders);

-- @q a8 | Insertion anomaly demo: adding a new restaurant forces a fake order line
START TRANSACTION;
INSERT INTO orders (order_id, order_datetime, customer_id, customer_name,
                    restaurant_id, restaurant_name, restaurant_cuisine,
                    item_id, quantity, line_total)
VALUES (NULL, NULL, NULL, NULL, 43, 'Taco Town', 'Mexican', NULL, NULL, NULL);
SELECT COUNT(*) AS row_count,
       COUNT(DISTINCT order_id) AS distinct_orders,
       SUM(order_id IS NULL) AS lines_without_order,
       SUM(customer_id IS NULL) AS lines_without_customer
FROM orders;
ROLLBACK;

-- ---------------------------------------------------------------------
-- DELETION ANOMALY
-- Customer 13 (Sean Ortiz) has 4 orders on 6 lines. If those orders
-- are deleted (for example, removed after a refund dispute), the only
-- copy of his name, email and zip in this table is gone too.
-- ---------------------------------------------------------------------

-- @q a9 | Deletion anomaly demo: delete customer 13's orders and the customer disappears
START TRANSACTION;
SELECT DISTINCT customer_id, customer_name, customer_email, customer_zip
FROM orders WHERE customer_id = 13;
DELETE FROM orders WHERE customer_id = 13;
SELECT COUNT(*) AS rows_left_for_customer_13
FROM orders WHERE customer_id = 13;
ROLLBACK;

-- @q a10 | Deletion anomaly demo: deleting the 19 lines of item 34 erases the item's name, category and price
START TRANSACTION;
SELECT DISTINCT item_id, item_name, LOWER(item_category) AS item_category, unit_price
FROM orders WHERE item_id = 34;
DELETE FROM orders WHERE item_id = 34;
SELECT COUNT(*) AS rows_left_for_item_34
FROM orders WHERE item_id = 34;
ROLLBACK;
