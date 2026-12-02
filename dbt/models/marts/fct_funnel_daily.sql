-- One row per day and session channel: how many visits reached each step.
with sessions as (
    select
        session_id,
        min(event_date) as session_date,
        any_value(session_channel) as channel,
        any_value(browser) as browser,
        max(if(event_type = 'product', 1, 0)) as viewed_product,
        max(if(event_type = 'cart', 1, 0)) as added_to_cart,
        max(if(event_type = 'purchase', 1, 0)) as purchased
    from {{ ref('stg_web_events') }}
    group by 1
)

select
    session_date as report_date,
    channel,
    browser,
    count(*) as sessions,
    sum(viewed_product) as sessions_viewed_product,
    sum(added_to_cart) as sessions_added_to_cart,
    sum(purchased) as sessions_purchased
from sessions
group by 1, 2, 3
