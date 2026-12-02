-- One row per period and product category: sales, margin and return rate.
select
    p.period,
    p.period_sort,
    f.department,
    f.category,
    round(sum(if(f.is_completed_sale, f.revenue, 0)), 2) as revenue,
    countif(f.is_completed_sale) as items_sold,
    round(safe_divide(sum(if(f.is_completed_sale, f.gross_margin, 0)), sum(if(f.is_completed_sale, f.revenue, 0))), 4) as margin_pct,
    round(safe_divide(countif(f.is_returned), count(*)), 4) as return_rate
from {{ ref('rpt_periods') }} p
join {{ ref('fct_order_lines') }} f on f.order_date between p.start_date and p.end_date
group by 1, 2, 3, 4
