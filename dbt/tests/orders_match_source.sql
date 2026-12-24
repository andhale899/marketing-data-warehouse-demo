-- Fails if any period on the dashboard shows a different number of orders, or different revenue,
-- than the store's own tables give for the same days.
with source_truth as (
    select
        p.period,
        count(distinct o.order_id) as orders,
        round(sum(oi.sale_price), 2) as revenue
    from {{ ref('rpt_periods') }} p
    join {{ source('store', 'orders') }} o on date(o.created_at) between p.start_date and p.end_date
    join {{ source('store', 'order_items') }} oi using (order_id)
    where lower(o.status) not in ('cancelled', 'returned')
    group by 1
)

select s.period, s.orders as source_orders, k.orders as reported_orders,
       s.revenue as source_revenue, k.revenue as reported_revenue
from source_truth s
full outer join {{ ref('rpt_kpi_period') }} k using (period)
where s.orders is distinct from k.orders
   or abs(coalesce(s.revenue, 0) - coalesce(k.revenue, 0)) > 0.05
