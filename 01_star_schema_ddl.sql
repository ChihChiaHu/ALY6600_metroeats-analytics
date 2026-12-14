-- =====================================================================
-- ALY 6600, Final Project, Milestone 3
-- Justin (Chih Chia), Hu
-- Star schema DDL. dbt builds these tables. This script documents the
-- design with its keys and constraints. Run it on an empty database.
-- Surrogate keys are 32-character hashes so they stay the same on rebuild.
-- =====================================================================

-- DIMENSIONS ----------------------------------------------------------

CREATE TABLE dim_date (
    date_key            INT          PRIMARY KEY,   -- YYYYMMDD
    full_date           DATE         NOT NULL UNIQUE,
    day_of_week         INT          NOT NULL,      -- 1 = Monday
    day_name            VARCHAR(10)  NOT NULL,
    is_weekend          BOOLEAN      NOT NULL,
    month_number        INT          NOT NULL,
    month_name          VARCHAR(10)  NOT NULL,
    year_month          CHAR(7)      NOT NULL,
    quarter_number      INT          NOT NULL,
    year_number         INT          NOT NULL,
    is_complete_month   BOOLEAN      NOT NULL       -- FALSE for Feb 2025
);

CREATE TABLE dim_customer (                         -- SCD Type 2
    customer_key        CHAR(32)     PRIMARY KEY,   -- Surrogate key
    customer_id         INT          NOT NULL,      -- Natural key, repeats per version
    first_name          VARCHAR(50)  NOT NULL,
    last_name           VARCHAR(50)  NOT NULL,
    customer_name       VARCHAR(101) NOT NULL,
    email               VARCHAR(100),
    phone               VARCHAR(20),
    zip                 VARCHAR(5)   NOT NULL,      -- Type 2
    city                VARCHAR(50)  NOT NULL,      -- Type 2
    state               CHAR(2)      NOT NULL,      -- Type 2
    loyalty_tier        VARCHAR(10)  NOT NULL,      -- Type 2
    signup_date         DATE         NOT NULL,
    effective_date      DATE         NOT NULL,
    expiration_date     DATE         DEFAULT '9999-12-31' NOT NULL,
    is_current          CHAR(1)      DEFAULT 'Y' NOT NULL,
    UNIQUE (customer_id, effective_date)
);

CREATE TABLE dim_restaurant (                       -- SCD Type 2
    restaurant_key      CHAR(32)     PRIMARY KEY,   -- Surrogate key
    restaurant_id       INT          NOT NULL,      -- Natural key, repeats per version
    restaurant_name     VARCHAR(100) NOT NULL,
    brand_name          VARCHAR(100) NOT NULL,
    cuisine             VARCHAR(30)  NOT NULL,
    zip                 VARCHAR(5)   NOT NULL,
    city                VARCHAR(50)  NOT NULL,
    state               CHAR(2)      NOT NULL,
    commission_rate     DECIMAL(4,2) NOT NULL,      -- Type 2
    is_active           BOOLEAN      NOT NULL,      -- Type 2
    effective_date      DATE         NOT NULL,
    expiration_date     DATE         DEFAULT '9999-12-31' NOT NULL,
    is_current          CHAR(1)      DEFAULT 'Y' NOT NULL,
    UNIQUE (restaurant_id, effective_date)
);

CREATE TABLE dim_item (
    item_key            CHAR(32)     PRIMARY KEY,   -- Surrogate key
    item_id             INT          NOT NULL UNIQUE, -- Natural key
    item_name           VARCHAR(50)  NOT NULL,
    item_category       VARCHAR(30)  NOT NULL,
    item_type           VARCHAR(10)  NOT NULL,      -- Food or Beverage
    list_price          DECIMAL(6,2) NOT NULL,
    price_band          VARCHAR(15)  NOT NULL
);

CREATE TABLE dim_driver (
    driver_key          CHAR(32)     PRIMARY KEY,   -- Surrogate key
    driver_id           INT          NOT NULL UNIQUE, -- Natural key
    driver_name         VARCHAR(50)  NOT NULL,
    vehicle_type        VARCHAR(20)  NOT NULL,
    region              VARCHAR(20)  NOT NULL,
    hire_date           DATE         NOT NULL,
    hire_year           INT          NOT NULL,
    driver_status       VARCHAR(10)  NOT NULL
);

-- FACTS ---------------------------------------------------------------

-- Grain: one row per order line item
CREATE TABLE fct_order_line (
    order_line_key      CHAR(32)     PRIMARY KEY,
    date_key            INT          NOT NULL REFERENCES dim_date (date_key),
    customer_key        CHAR(32)     NOT NULL REFERENCES dim_customer (customer_key),
    restaurant_key      CHAR(32)     NOT NULL REFERENCES dim_restaurant (restaurant_key),
    driver_key          CHAR(32)     NOT NULL REFERENCES dim_driver (driver_key),
    item_key            CHAR(32)     NOT NULL REFERENCES dim_item (item_key),
    order_id            INT          NOT NULL,      -- DD
    line_number         INT          NOT NULL,      -- DD
    payment_method      VARCHAR(20)  NOT NULL,      -- DD
    order_status        VARCHAR(20)  NOT NULL,      -- DD
    is_quantity_outlier BOOLEAN      NOT NULL,      -- quantity = 99
    is_reportable_sale  BOOLEAN      NOT NULL,      -- delivered and not an outlier
    quantity            INT          NOT NULL,
    unit_price          DECIMAL(6,2) NOT NULL,
    gross_amount        DECIMAL(8,2) NOT NULL,
    discount_amount     DECIMAL(6,2),               -- NULL = not recorded
    net_amount          DECIMAL(9,2) NOT NULL,
    commission_amount   DECIMAL(12,4) NOT NULL,
    UNIQUE (order_id, line_number)
);

-- Grain: one row per order
CREATE TABLE fct_order (
    order_id            INT          PRIMARY KEY,   -- DD
    date_key            INT          NOT NULL REFERENCES dim_date (date_key),
    customer_key        CHAR(32)     NOT NULL REFERENCES dim_customer (customer_key),
    restaurant_key      CHAR(32)     NOT NULL REFERENCES dim_restaurant (restaurant_key),
    driver_key          CHAR(32)     NOT NULL REFERENCES dim_driver (driver_key),
    payment_method      VARCHAR(20)  NOT NULL,      -- DD
    order_status        VARCHAR(20)  NOT NULL,      -- DD
    order_datetime      TIMESTAMP    NOT NULL,
    line_count          INT          NOT NULL,
    tip_amount          DECIMAL(6,2)                -- NULL = not recorded
);
