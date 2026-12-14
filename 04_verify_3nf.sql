-- =====================================================================
-- ALY 6600, Final Project, Milestone 1
-- Justin (Chih Chia), Hu
-- 04_verify_3nf.sql
-- Tool: MySQL Workbench
-- =====================================================================

USE metroeats_3nf;

-- ---------------------------------------------------------------------
-- UPDATE ANOMALY: resolved
-- ---------------------------------------------------------------------

-- @q v1 | Update anomaly fixed: no customer has more than one city
SELECT o.customer_id, COUNT(DISTINCT z.city) AS distinct_cities
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN zip_codes z ON c.zip = z.zip
GROUP BY o.customer_id
HAVING COUNT(DISTINCT z.city) > 1;

-- @q v2 | Update anomaly fixed: customer 5 now has one city for every order
SELECT c.customer_id, c.first_name, c.last_name, z.zip, z.city,
       COUNT(o.order_id) AS orders
FROM customers c
JOIN zip_codes z ON c.zip = z.zip
JOIN orders o ON o.customer_id = c.customer_id
WHERE c.customer_id = 5
GROUP BY c.customer_id, c.first_name, c.last_name, z.zip, z.city;

-- @q v3 | Update anomaly fixed: a zip can only be stored once (EXPECTED ERROR on the INSERT)
SELECT zip, city, state FROM zip_codes WHERE zip = '78704';
INSERT INTO zip_codes VALUES ('78704', 'Round Rock', 'TX');

-- @q v4 | Update anomaly fixed: email change is one UPDATE on one row, every order sees it
START TRANSACTION;
UPDATE customers
SET email = 'sean.ortiz.new@example.com'
WHERE customer_id = 13;
SELECT c.customer_id, c.email, COUNT(DISTINCT o.order_id) AS orders,
       COUNT(*) AS order_lines
FROM customers c
JOIN orders o       ON o.customer_id = c.customer_id
JOIN order_lines ol ON ol.order_id = o.order_id
WHERE c.customer_id = 13
GROUP BY c.customer_id, c.email;
ROLLBACK;

-- @q v5 | Update anomaly fixed: each item has exactly one category spelling
SELECT COUNT(*) AS items,
       COUNT(DISTINCT item_category COLLATE utf8mb4_bin) AS category_spellings
FROM items;

-- ---------------------------------------------------------------------
-- INSERTION ANOMALY: resolved
-- ---------------------------------------------------------------------

-- @q v6 | Insertion anomaly fixed: a new restaurant can be added without any order
START TRANSACTION;
INSERT INTO restaurants VALUES (43, 'Taco Town', 'Mexican');
SELECT r.restaurant_id, r.restaurant_name, r.cuisine,
       COUNT(o.order_id) AS orders
FROM restaurants r
LEFT JOIN orders o ON o.restaurant_id = r.restaurant_id
WHERE r.restaurant_id = 43
GROUP BY r.restaurant_id, r.restaurant_name, r.cuisine;
SELECT COUNT(*) AS order_count, SUM(customer_id IS NULL) AS orders_without_customer
FROM orders;
ROLLBACK;

-- @q v7 | Insertion protection: an order for a customer that does not exist is rejected (EXPECTED ERROR)
INSERT INTO orders (order_id, order_datetime, customer_id, restaurant_id,
                    driver_id, payment_method, order_status, tip)
VALUES (999999, '2025-02-05 12:00:00', 999, 1, 1, 'Card', 'Delivered', 2.00);

-- ---------------------------------------------------------------------
-- DELETION ANOMALY: resolved
-- ---------------------------------------------------------------------

-- @q v8 | Deletion anomaly fixed: deleting customer 13's orders keeps the customer
START TRANSACTION;
DELETE ol FROM order_lines ol
JOIN orders o ON ol.order_id = o.order_id
WHERE o.customer_id = 13;
DELETE FROM orders WHERE customer_id = 13;
SELECT c.customer_id, c.first_name, c.last_name, c.email, c.zip,
       (SELECT COUNT(*) FROM orders o WHERE o.customer_id = 13) AS orders_left
FROM customers c
WHERE c.customer_id = 13;
ROLLBACK;

-- @q v9 | Deletion anomaly fixed: deleting every line of item 34 keeps the item
START TRANSACTION;
DELETE FROM order_lines WHERE item_id = 34;
SELECT i.item_id, i.item_name, i.item_category, i.unit_price,
       (SELECT COUNT(*) FROM order_lines ol WHERE ol.item_id = 34) AS lines_left
FROM items i
WHERE i.item_id = 34;
ROLLBACK;
