-- Fails if a later funnel step ever has more sessions than the step before it.
select *
from {{ ref('fct_funnel_daily') }}
where sessions_viewed_product > sessions
   or sessions_added_to_cart > sessions_viewed_product
   or sessions_purchased > sessions_added_to_cart
