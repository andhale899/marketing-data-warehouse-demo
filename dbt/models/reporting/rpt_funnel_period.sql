-- One row per period and funnel step: how many sessions reach each step, and the share of all sessions.
with totals as (
    select
        p.period,
        p.period_sort,
        sum(f.sessions) as sessions,
        sum(f.sessions_viewed_product) as viewed_product,
        sum(f.sessions_added_to_cart) as added_to_cart,
        sum(f.sessions_purchased) as purchased
    from {{ ref('rpt_periods') }} p
    join {{ ref('fct_funnel_daily') }} f on f.report_date between p.start_date and p.end_date
    group by 1, 2
)

select period, period_sort, step_sort, step, step_sessions as sessions,
       round(safe_divide(step_sessions, sessions), 4) as share_of_sessions
from totals,
unnest([
    struct(1 as step_sort, '1 All sessions' as step, sessions as step_sessions),
    struct(2, '2 Viewed a product', viewed_product),
    struct(3, '3 Added to cart', added_to_cart),
    struct(4, '4 Purchased', purchased)
])
