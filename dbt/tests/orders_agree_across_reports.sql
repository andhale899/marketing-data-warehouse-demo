-- Fails if the channel, customer or funnel tables disagree with the headline order count.
with counts as (
    select period, 'channel' as report, sum(orders) as orders from {{ ref('rpt_channel_period') }} group by 1
    union all
    select period, 'customer', sum(orders) from {{ ref('rpt_customer_period') }} group by 1
    union all
    select period, 'funnel', sum(if(step_sort = 4, sessions, 0)) from {{ ref('rpt_funnel_period') }} group by 1
)

select c.period, c.report, c.orders, k.orders as headline_orders
from counts c
join {{ ref('rpt_kpi_period') }} k using (period)
where c.orders != k.orders
