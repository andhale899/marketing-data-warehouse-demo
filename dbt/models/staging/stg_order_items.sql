-- The order date comes from the order, not the item: in the source, items of one order can carry
-- different timestamps, and dating them one by one would count the same order on several days.
select
    oi.id as order_item_id,
    oi.order_id,
    oi.user_id as customer_id,
    oi.product_id,
    lower(oi.status) as status,
    date(o.created_at) as order_date,
    oi.sale_price as revenue
from {{ source('store', 'order_items') }} oi
join {{ source('store', 'orders') }} o using (order_id)
where date(o.created_at) <= {{ last_settled_day() }}
