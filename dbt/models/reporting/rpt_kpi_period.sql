-- One row per period: the headline numbers, ratios already calculated, with change vs the period before.
with cur as (
    select
        p.period,
        p.period_sort,
        p.start_date,
        p.end_date,
        sum(f.revenue) as revenue,
        sum(f.orders) as orders,
        sum(f.gross_margin) as gross_margin,
        sum(f.spend) as spend,
        sum(if(f.is_paid_channel, f.revenue, 0)) as paid_revenue,
        sum(f.new_customers) as new_customers
    from {{ ref('rpt_periods') }} p
    join {{ ref('fct_channel_daily') }} f on f.report_date between p.start_date and p.end_date
    group by 1, 2, 3, 4
),

prev as (
    select
        p.period,
        sum(f.revenue) as revenue,
        sum(f.orders) as orders,
        sum(f.gross_margin) as gross_margin,
        sum(f.spend) as spend,
        sum(f.new_customers) as new_customers
    from {{ ref('rpt_periods') }} p
    join {{ ref('fct_channel_daily') }} f on f.report_date between p.prev_start_date and p.prev_end_date
    group by 1
)

select
    c.period,
    c.period_sort,
    c.start_date,
    c.end_date,
    round(c.revenue, 2) as revenue,
    c.orders,
    round(safe_divide(c.revenue, c.orders), 2) as aov,
    round(c.gross_margin, 2) as gross_margin,
    round(safe_divide(c.gross_margin, c.revenue), 4) as margin_pct,
    round(c.spend, 2) as ad_spend,
    -- roas is blended (all revenue / ad spend); paid_roas counts only revenue from paid channels
    round(safe_divide(c.revenue, c.spend), 2) as roas,
    round(safe_divide(c.paid_revenue, c.spend), 2) as paid_roas,
    round(safe_divide(c.spend, c.orders), 2) as cost_per_order,
    c.new_customers,
    round(safe_divide(c.spend, c.new_customers), 2) as cost_per_new_customer,
    round(safe_divide(c.revenue - p.revenue, p.revenue), 4) as revenue_change_pct,
    round(safe_divide(c.orders - p.orders, p.orders), 4) as orders_change_pct,
    round(safe_divide(c.spend - p.spend, p.spend), 4) as ad_spend_change_pct,
    round(safe_divide(safe_divide(c.revenue, c.spend) - safe_divide(p.revenue, p.spend), safe_divide(p.revenue, p.spend)), 4) as roas_change_pct
from cur c
left join prev p using (period)
