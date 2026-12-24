-- One row per month, last 24 complete months: trend lines with ratios ready to plot.
-- The running month is left out, because a part month reads as a sudden drop on a chart.
with last_month as (
    select date_trunc(date_add(max(end_date), interval 1 day), month) as first_open_month
    from {{ ref('rpt_periods') }}
)

select
    date_trunc(report_date, month) as month,
    round(sum(revenue), 2) as revenue,
    sum(orders) as orders,
    round(safe_divide(sum(revenue), sum(orders)), 2) as aov,
    round(sum(gross_margin), 2) as gross_margin,
    round(safe_divide(sum(gross_margin), sum(revenue)), 4) as margin_pct,
    round(sum(spend), 2) as ad_spend,
    round(safe_divide(sum(revenue), sum(spend)), 2) as roas,
    round(safe_divide(sum(if(is_paid_channel, revenue, 0)), sum(spend)), 2) as paid_roas,
    round(safe_divide(sum(spend), sum(orders)), 2) as cost_per_order,
    sum(new_customers) as new_customers
from {{ ref('fct_channel_daily') }}
cross join last_month
where report_date >= date_sub(first_open_month, interval 24 month)
  and report_date < first_open_month
group by 1
