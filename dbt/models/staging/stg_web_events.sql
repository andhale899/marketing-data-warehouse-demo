select
    id as event_id,
    session_id,
    user_id as customer_id,
    date(created_at) as event_date,
    event_type,
    browser,
    case traffic_source
        when 'Adwords' then 'Paid Search'
        when 'Facebook' then 'Paid Social'
        when 'YouTube' then 'Video'
        when 'Email' then 'Email'
        when 'Organic' then 'Organic'
        else 'Other'
    end as session_channel
from {{ source('store', 'events') }}
where date(created_at) <= {{ last_settled_day() }}
