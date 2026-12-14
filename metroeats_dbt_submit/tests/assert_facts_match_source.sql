-- Business rule: the star schema must hold the same lines, revenue and tips
-- as the source (5,011 lines, 182,668.14 revenue, 6,587.50 tips).
-- Why it matters here: lines can be lost or duplicated in the Type 2 joins,
-- and tip can be double counted. This test catches both at the total level.
with source_totals as (

    select
        count(*)        as line_count,
        sum(line_total) as revenue,
        (select sum(tip) from (
            select distinct order_id, tip from {{ ref('stg_orders') }}
        ) as t)         as tips
    from {{ ref('stg_orders') }}

),

fact_totals as (

    select
        count(*)          as line_count,
        sum(gross_amount) as revenue,
        (select sum(tip_amount) from {{ ref('fct_order') }}) as tips
    from {{ ref('fct_order_line') }}

)

select s.*, f.*
from source_totals s
cross join fact_totals f
where s.line_count <> f.line_count
   or s.revenue <> f.revenue
   or s.tips <> f.tips
