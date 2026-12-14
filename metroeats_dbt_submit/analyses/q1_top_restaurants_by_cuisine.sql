-- Q1: Within each cuisine, which two restaurants bring in the most revenue,
--     and what share of the cuisine's revenue is each one?
-- Techniques: CTE, RANK, SUM OVER
WITH restaurant_revenue AS (
    SELECT r.cuisine,
           r.restaurant_name,
           SUM(f.gross_amount)      AS revenue,
           SUM(f.commission_amount) AS commission
    FROM {{ ref('fct_order_line') }} f
      JOIN {{ ref('dim_restaurant') }} r ON f.restaurant_key = r.restaurant_key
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
ORDER BY cuisine, revenue_rank
