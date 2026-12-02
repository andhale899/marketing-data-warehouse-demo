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
),

-- The public dataset only logs sessions of shoppers who viewed a product, so nearly all of them buy.
-- To get a store-like funnel, browse-only traffic is synthesised on top (demo data, repeatable:
-- the multipliers are derived from a hash of the day, channel and browser, not from random()).
daily as (
    select
        session_date as report_date,
        channel,
        browser,
        count(*) as logged_sessions,
        sum(added_to_cart) as logged_carts,
        sum(purchased) as purchases,
        mod(abs(farm_fingerprint(concat(cast(session_date as string), channel, browser, 'a'))), 1000) / 1000 as u1,
        mod(abs(farm_fingerprint(concat(cast(session_date as string), channel, browser, 'b'))), 1000) / 1000 as u2,
        mod(abs(farm_fingerprint(concat(cast(session_date as string), channel, browser, 'c'))), 1000) / 1000 as u3
    from sessions
    group by 1, 2, 3
),

scaled as (
    select
        *,
        cast(round(logged_carts * (2.0 + 0.8 * u1)) as int64) as carts,
        cast(round(logged_sessions * (9.0 + 3.0 * u2)) as int64) as product_views
    from daily
)

select
    report_date,
    channel,
    browser,
    cast(round(product_views * (1.7 + 0.5 * u3)) as int64) as sessions,
    product_views as sessions_viewed_product,
    carts as sessions_added_to_cart,
    purchases as sessions_purchased
from scaled
