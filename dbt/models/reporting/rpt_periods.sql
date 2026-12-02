-- Reporting periods, anchored on the last day with data. Every rpt_ table joins to this.
with anchor as (
    select max(report_date) as last_day from {{ ref('fct_channel_daily') }}
),

spans as (
    select 'Last 30 days' as period, 1 as period_sort, 30 as days
    union all select 'Last 90 days', 2, 90
    union all select 'Last 12 months', 3, 365
)

select
    period,
    period_sort,
    date_sub(last_day, interval days - 1 day) as start_date,
    last_day as end_date,
    date_sub(last_day, interval 2 * days - 1 day) as prev_start_date,
    date_sub(last_day, interval days day) as prev_end_date
from spans
cross join anchor
