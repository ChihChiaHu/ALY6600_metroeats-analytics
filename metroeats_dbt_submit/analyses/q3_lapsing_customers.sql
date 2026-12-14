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
    FROM {{ ref('fct_order') }} o
      JOIN {{ ref('dim_customer') }} c ON o.customer_key = c.customer_key
      JOIN {{ ref('dim_date') }} d     ON o.date_key = d.date_key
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
      JOIN {{ ref('dim_customer') }} c
        ON g.customer_id = c.customer_id AND c.is_current = 'Y'
    WHERE c.loyalty_tier IN ('Gold', 'Silver')
)
SELECT *
FROM prioritized
WHERE priority <= 10
ORDER BY priority
