-- One row per period, country and customer type (new or returning): who is buying and from where.
select
    p.period,
    p.period_sort,
    f.country,
    f.customer_type,
    round(sum(f.revenue), 2) as revenue,
    count(distinct f.order_id) as orders,
    count(distinct f.customer_id) as customers,
    round(safe_divide(sum(f.revenue), count(distinct f.order_id)), 2) as aov
from {{ ref('rpt_periods') }} p
join {{ ref('fct_order_lines') }} f on f.order_date between p.start_date and p.end_date
where f.is_completed_sale
group by 1, 2, 3, 4
