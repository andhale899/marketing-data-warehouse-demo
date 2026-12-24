-- One row per day and session channel: how many visits reached each step.
with sessions as (
    select
        e.session_id,
        -- a session that started an order is dated like the order, so purchases match the order count
        coalesce(any_value(p.order_date), min(e.event_date)) as session_date,
        any_value(e.session_channel) as channel,
        any_value(e.browser) as browser,
        max(if(e.event_type = 'cart', 1, 0)) as added_to_cart,
        coalesce(logical_or(p.is_completed_sale), false) as started_completed_order
    from {{ ref('stg_web_events') }} e
    left join {{ ref('stg_purchase_sessions') }} p using (session_id)
    group by 1
),

-- The purchase step is the store's real order count. The steps above it are simulated: the public
-- dataset logs only shoppers who viewed a product, and about one session in four buys, so
-- browse-only traffic is scaled up to look like a real store (demo data, repeatable: the
-- multipliers come from a hash of the day, channel and browser, not from random()).
daily as (
    select
        session_date as report_date,
        channel,
        browser,
        count(*) as logged_sessions,
        sum(added_to_cart) as logged_carts,
        countif(started_completed_order) as purchases,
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
