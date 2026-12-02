-- One row per day and marketing channel: what was spent and what came back.
with sales as (
    select
        order_date as report_date,
        channel,
        count(distinct order_id) as orders,
        sum(revenue) as revenue,
        sum(gross_margin) as gross_margin,
        count(distinct if(customer_type = 'New customer', customer_id, null)) as new_customers
    from {{ ref('fct_order_lines') }}
    where is_completed_sale
    group by 1, 2
),

spend as (
    select
        spend_date as report_date,
        channel,
        sum(spend) as spend,
        sum(clicks) as clicks,
        sum(impressions) as impressions
    from {{ ref('stg_ad_spend') }}
    group by 1, 2
)

select
    report_date,
    channel,
    channel in ('Paid Search', 'Display', 'Paid Social') as is_paid_channel,
    coalesce(s.spend, 0) as spend,
    coalesce(s.clicks, 0) as clicks,
    coalesce(s.impressions, 0) as impressions,
    coalesce(o.orders, 0) as orders,
    coalesce(o.revenue, 0) as revenue,
    coalesce(o.gross_margin, 0) as gross_margin,
    coalesce(o.new_customers, 0) as new_customers
from sales o
full outer join spend s using (report_date, channel)
