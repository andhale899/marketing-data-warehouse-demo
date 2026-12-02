select
    id as product_id,
    name as product_name,
    brand,
    category,
    department,
    cost as unit_cost,
    retail_price
from {{ source('store', 'products') }}
