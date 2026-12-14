-- =====================================================================
-- ALY 6600, Final Project, Milestone 1
-- Justin (Chih Chia), Hu
-- 00_create_and_load.sql
-- Tool: MySQL Workbench
-- =====================================================================

CREATE DATABASE metroeats CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE metroeats;

-- ---------- raw tables ----

CREATE TABLE customers (
    customer_id   INT,
    first_name    VARCHAR(50),
    last_name     VARCHAR(50),
    email         VARCHAR(100),
    phone         VARCHAR(20),
    zip           VARCHAR(5),
    city          VARCHAR(50),
    state         CHAR(2),
    loyalty_tier  VARCHAR(10),
    signup_date   DATE
);

CREATE TABLE restaurants (
    restaurant_id   INT,
    restaurant_name VARCHAR(100),
    cuisine         VARCHAR(30),
    zip             VARCHAR(5),
    city            VARCHAR(50),
    state           CHAR(2),
    commission_rate DECIMAL(4,2),
    is_active       TINYINT
);

CREATE TABLE menu_items (
    item_id       INT,
    restaurant_id INT,
    item_name     VARCHAR(50),
    item_category VARCHAR(30),
    base_price    DECIMAL(6,2)
);

CREATE TABLE drivers (
    driver_id    INT,
    driver_name  VARCHAR(50),
    vehicle_type VARCHAR(20),
    region       VARCHAR(20),
    hire_date    DATE,
    status       VARCHAR(10)
);

CREATE TABLE orders (
    order_id           INT,
    order_datetime     DATETIME,
    customer_id        INT,
    customer_name      VARCHAR(100),
    customer_email     VARCHAR(100),
    customer_city      VARCHAR(50),
    customer_zip       VARCHAR(5),
    customer_state     CHAR(2),
    restaurant_id      INT,
    restaurant_name    VARCHAR(100),
    restaurant_cuisine VARCHAR(30),
    driver_id          INT,
    item_id            INT,
    item_name          VARCHAR(50),
    item_category      VARCHAR(30),
    unit_price         DECIMAL(6,2),
    quantity           INT,
    line_total         DECIMAL(8,2),
    discount           INT,
    tip                DECIMAL(6,2),
    payment_method     VARCHAR(20),
    order_status       VARCHAR(20)
);



UPDATE customers
SET email = NULLIF(email, ''),
    phone = NULLIF(phone, ''),
    zip   = LPAD(zip, 5, '0');

SET SQL_SAFE_UPDATES = 1;

SELECT
  (SELECT COUNT(*) FROM orders)                         AS orders_rows,      
  (SELECT SUM(email IS NULL) FROM customers)            AS email_null,       
  (SELECT SUM(phone IS NULL) FROM customers)            AS phone_null,       
  (SELECT SUM(discount IS NULL) FROM orders)            AS discount_null,    
  (SELECT SUM(tip IS NULL) FROM orders)                 AS tip_null,         
  (SELECT SUM(customer_email IS NULL) FROM orders)      AS cust_email_null,  
  (SELECT COUNT(*) FROM customers WHERE zip = '02108')  AS boston_zip;       
