select
    id as order_item_id,
    order_id,
    user_id as customer_id,
    product_id,
    lower(status) as status,
    date(created_at) as order_date,
    sale_price as revenue
from {{ source('store', 'order_items') }}
-- complete days only
where date(created_at) < current_date()
