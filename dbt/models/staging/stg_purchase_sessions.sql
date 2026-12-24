-- One row per order: the web session that started it.
-- The public event log writes one purchase session per item, in the same sequence as the shopper's
-- items, so the nth purchase session of a shopper belongs to their nth item. Keeping the first
-- session of each order gives one purchase per order.
with purchase_sessions as (
    select
        session_id,
        user_id,
        row_number() over (partition by user_id order by max(created_at), session_id) as purchase_number
    from {{ source('store', 'events') }}
    where user_id is not null and event_type = 'purchase'
    group by session_id, user_id
),

items as (
    select
        order_id,
        user_id,
        row_number() over (partition by user_id order by created_at, id) as purchase_number
    from {{ source('store', 'order_items') }}
)

select
    i.order_id,
    s.session_id,
    date(o.created_at) as order_date,
    lower(o.status) not in ('cancelled', 'returned') as is_completed_sale
from items i
join purchase_sessions s using (user_id, purchase_number)
join {{ source('store', 'orders') }} o using (order_id)
qualify row_number() over (partition by i.order_id order by i.purchase_number) = 1
