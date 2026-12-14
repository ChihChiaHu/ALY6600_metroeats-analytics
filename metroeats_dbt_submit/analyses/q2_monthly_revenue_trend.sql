-- Q2: How did revenue move month by month in 2024? Show the running YTD total,
--     the 3-month moving average and the change from the previous month.
-- Techniques: CTE, SUM OVER (running total), AVG OVER (moving average), LAG
WITH monthly AS (
    SELECT d.year_month,
           SUM(f.gross_amount) AS revenue
    FROM {{ ref('fct_order_line') }} f
      JOIN {{ ref('dim_date') }} d ON f.date_key = d.date_key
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
ORDER BY year_month
