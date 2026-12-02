-- One row per month (last 24 full months plus the current one): trend lines with ratios ready to plot.
select
    date_trunc(report_date, month) as month,
    round(sum(revenue), 2) as revenue,
    sum(orders) as orders,
    round(safe_divide(sum(revenue), sum(orders)), 2) as aov,
    round(sum(gross_margin), 2) as gross_margin,
    round(safe_divide(sum(gross_margin), sum(revenue)), 4) as margin_pct,
    round(sum(spend), 2) as ad_spend,
    round(safe_divide(sum(revenue), sum(spend)), 2) as roas,
    round(safe_divide(sum(spend), sum(orders)), 2) as cost_per_order,
    sum(new_customers) as new_customers
from {{ ref('fct_channel_daily') }}
where report_date >= date_sub(date_trunc((select max(end_date) from {{ ref('rpt_periods') }}), month), interval 24 month)
group by 1
