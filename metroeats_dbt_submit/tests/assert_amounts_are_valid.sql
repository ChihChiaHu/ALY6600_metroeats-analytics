-- Business rule: every line must have a positive quantity and gross amount,
-- and a discount can never be larger than the line itself.
-- Why it matters here: discount is NULL on 15.6% of lines and its unit is not
-- documented. I assume dollars. If it were ever sent as a percentage (15
-- instead of 1.50), net_amount would turn negative and this test would fail.
select order_line_key, quantity, gross_amount, discount_amount, net_amount
from {{ ref('fct_order_line') }}
where quantity <= 0
   or gross_amount <= 0
   or net_amount < 0
