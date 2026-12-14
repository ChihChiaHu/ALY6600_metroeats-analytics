-- =====================================================================
-- ALY 6600, Final Project, Milestone 1
-- Justin (Chih Chia), Hu
-- 05_qa_support.sql
-- Tool: MySQL Workbench
-- =====================================================================

-- @q q1 | Q1: customer_id determines zip (each customer has exactly one zip)
SELECT COUNT(*) AS customers_with_more_than_one_zip
FROM (SELECT customer_id FROM metroeats.orders
      GROUP BY customer_id HAVING COUNT(DISTINCT customer_zip) > 1) t;

-- @q q2 | Q1: zip determines city and state, but city does not determine zip
SELECT customer_zip, GROUP_CONCAT(DISTINCT customer_city) AS cities,
       GROUP_CONCAT(DISTINCT customer_state) AS states,
       COUNT(DISTINCT customer_id) AS customers
FROM metroeats.orders
GROUP BY customer_zip
ORDER BY customer_zip;

-- @q q3 | Q1: restaurant_name determines restaurant_cuisine through restaurant_id
SELECT COUNT(*) AS restaurants_with_more_than_one_cuisine
FROM (SELECT restaurant_id FROM metroeats.orders
      GROUP BY restaurant_id HAVING COUNT(DISTINCT restaurant_cuisine) > 1) t;

-- @q q4 | Q3: revenue by cuisine and customer city, flat table (no joins)
SELECT restaurant_cuisine, customer_city,
       SUM(line_total) AS revenue, COUNT(DISTINCT order_id) AS orders
FROM metroeats.orders
WHERE LOWER(order_status) = 'delivered' AND quantity <> 99
GROUP BY restaurant_cuisine, customer_city
ORDER BY revenue DESC
LIMIT 5;

-- @q q5 | Q3: the same question against the 3NF tables (five joins)
SELECT r.cuisine AS restaurant_cuisine, z.city AS customer_city,
       SUM(i.unit_price * ol.quantity) AS revenue,
       COUNT(DISTINCT o.order_id) AS orders
FROM metroeats_3nf.order_lines ol
JOIN metroeats_3nf.items       i ON ol.item_id = i.item_id
JOIN metroeats_3nf.orders      o ON ol.order_id = o.order_id
JOIN metroeats_3nf.restaurants r ON o.restaurant_id = r.restaurant_id
JOIN metroeats_3nf.customers   c ON o.customer_id = c.customer_id
JOIN metroeats_3nf.zip_codes   z ON c.zip = z.zip
WHERE o.order_status = 'Delivered' AND ol.quantity <> 99
GROUP BY r.cuisine, z.city
ORDER BY revenue DESC
LIMIT 5;

-- @q q6 | Q4: candidate measures at the order-line grain
SELECT COUNT(*) AS order_lines,
       SUM(quantity) AS total_quantity,
       SUM(line_total) AS total_line_total,
       SUM(discount) AS total_discount,
       ROUND(AVG(unit_price), 2) AS avg_unit_price
FROM metroeats.orders;

-- @q q7 | Q4: tip is recorded at the order grain, not the line grain
SELECT 'summed over order lines' AS method, SUM(tip) AS total_tip
FROM metroeats.orders
UNION ALL
SELECT 'summed over orders', SUM(tip)
FROM metroeats_3nf.orders;
