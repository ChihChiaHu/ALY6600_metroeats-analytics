-- =====================================================================
-- ALY 6600, Final Project, Milestone 3
-- Justin (Chih Chia), Hu
-- Analytical queries on the star schema (DuckDB file metroeats.duckdb)
-- =====================================================================

-- Q1: Within each cuisine, which two restaurants bring in the most revenue,
--     and what share of the cuisine's revenue is each one?
-- Techniques: CTE, RANK, SUM OVER
WITH restaurant_revenue AS (
    SELECT r.cuisine,
           r.restaurant_name,
           SUM(f.gross_amount)      AS revenue,
           SUM(f.commission_amount) AS commission
    FROM fct_order_line f
      JOIN dim_restaurant r ON f.restaurant_key = r.restaurant_key
    WHERE f.is_reportable_sale
    GROUP BY r.cuisine, r.restaurant_name
),
ranked AS (
    SELECT cuisine, restaurant_name, revenue, commission,
           RANK() OVER (PARTITION BY cuisine ORDER BY revenue DESC) AS revenue_rank,
           SUM(revenue) OVER (PARTITION BY cuisine)                 AS cuisine_revenue
    FROM restaurant_revenue
)
SELECT cuisine, revenue_rank, restaurant_name, revenue,
       ROUND(100.0 * revenue / cuisine_revenue, 1) AS share_of_cuisine_pct,
       ROUND(commission, 2)                        AS commission
FROM ranked
WHERE revenue_rank <= 2
ORDER BY cuisine, revenue_rank;

-- Q2: How did revenue move month by month in 2024? Show the running YTD total,
--     the 3-month moving average and the change from the previous month.
-- Techniques: CTE, SUM OVER (running total), AVG OVER (moving average), LAG
WITH monthly AS (
    SELECT d.year_month,
           SUM(f.gross_amount) AS revenue
    FROM fct_order_line f
      JOIN dim_date d ON f.date_key = d.date_key
    WHERE f.is_reportable_sale
      AND d.year_number = 2024
    GROUP BY d.year_month
)
SELECT year_month, revenue,
       SUM(revenue) OVER (ORDER BY year_month) AS ytd_revenue,
       -- Left empty until there are three full months to average
       CASE WHEN COUNT(*) OVER (ORDER BY year_month) >= 3
            THEN ROUND(AVG(revenue) OVER (
                     ORDER BY year_month
                     ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2)
       END AS moving_avg_3m,
       revenue - LAG(revenue) OVER (ORDER BY year_month) AS mom_change,
       ROUND(100.0 * (revenue / LAG(revenue) OVER (ORDER BY year_month) - 1), 1) AS mom_change_pct
FROM monthly
ORDER BY year_month;

-- Q3: Which Gold and Silver customers have been quiet for much longer than
--     their own usual gap between orders? Top 10 by silence ratio.
-- Techniques: CTE, LAG, ROW_NUMBER
WITH customer_orders AS (
    SELECT c.customer_id,
           d.full_date AS order_date,
           LAG(d.full_date) OVER (
               PARTITION BY c.customer_id ORDER BY o.order_datetime
           ) AS previous_order_date,
           MAX(d.full_date) OVER () AS last_date_in_data
    FROM fct_order o
      JOIN dim_customer c ON o.customer_key = c.customer_key
      JOIN dim_date d     ON o.date_key = d.date_key
    WHERE o.order_status = 'Delivered'
),
customer_gaps AS (
    SELECT customer_id,
           COUNT(*)                                       AS delivered_orders,
           AVG(order_date - previous_order_date)          AS usual_gap_days,
           MAX(last_date_in_data) - MAX(order_date)       AS days_since_last_order
    FROM customer_orders
    GROUP BY customer_id
    HAVING COUNT(*) >= 10
),
prioritized AS (
    SELECT ROW_NUMBER() OVER (
               ORDER BY g.days_since_last_order / g.usual_gap_days DESC
           )                                                    AS priority,
           c.customer_name, c.loyalty_tier, c.city,
           g.delivered_orders,
           ROUND(g.usual_gap_days, 1)                           AS usual_gap_days,
           g.days_since_last_order,
           ROUND(g.days_since_last_order / g.usual_gap_days, 1) AS silence_ratio
    FROM customer_gaps g
      JOIN dim_customer c
        ON g.customer_id = c.customer_id AND c.is_current = 'Y'
    WHERE c.loyalty_tier IN ('Gold', 'Silver')
)
SELECT *
FROM prioritized
WHERE priority <= 10
ORDER BY priority;

