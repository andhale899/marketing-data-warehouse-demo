-- One row per period and marketing channel: where the money went and what it brought back.
select
    p.period,
    p.period_sort,
    f.channel,
    if(logical_or(f.is_paid_channel), 'Paid', 'Free') as channel_type,
    round(sum(f.revenue), 2) as revenue,
    sum(f.orders) as orders,
    round(safe_divide(sum(f.revenue), sum(f.orders)), 2) as aov,
    round(safe_divide(sum(f.gross_margin), sum(f.revenue)), 4) as margin_pct,
    round(sum(f.spend), 2) as ad_spend,
    round(safe_divide(sum(f.revenue), sum(f.spend)), 2) as roas,
    round(safe_divide(nullif(sum(f.spend), 0), sum(f.orders)), 2) as cost_per_order,
    sum(f.new_customers) as new_customers,
    round(safe_divide(nullif(sum(f.spend), 0), sum(f.new_customers)), 2) as cost_per_new_customer
from {{ ref('rpt_periods') }} p
join {{ ref('fct_channel_daily') }} f on f.report_date between p.start_date and p.end_date
group by 1, 2, 3
