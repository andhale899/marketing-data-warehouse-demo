-- One row per item sold. Powers sales, product and customer views.
with first_orders as (
    select customer_id, min(order_date) as first_order_date
    from {{ ref('stg_order_items') }}
    where status not in ('cancelled', 'returned')
    group by 1
)

select
    oi.order_item_id,
    oi.order_id,
    oi.order_date,
    oi.customer_id,
    c.country,
    c.gender,
    c.age_group,
    c.acquisition_channel as channel,
    p.product_name,
    p.brand,
    p.category,
    p.department,
    oi.status,
    oi.status not in ('cancelled', 'returned') as is_completed_sale,
    oi.status = 'returned' as is_returned,
    if(oi.order_date = f.first_order_date, 'New customer', 'Returning customer') as customer_type,
    oi.revenue,
    p.unit_cost as cost,
    oi.revenue - p.unit_cost as gross_margin
from {{ ref('stg_order_items') }} oi
join {{ ref('stg_customers') }} c using (customer_id)
join {{ ref('stg_products') }} p using (product_id)
left join first_orders f using (customer_id)
