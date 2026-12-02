-- Names, emails and addresses are left behind on purpose: the warehouse does not need them.
select
    id as customer_id,
    country,
    gender,
    case
        when age < 25 then '18-24'
        when age < 35 then '25-34'
        when age < 45 then '35-44'
        when age < 55 then '45-54'
        else '55+'
    end as age_group,
    case traffic_source
        when 'Search' then 'Paid Search'
        when 'Display' then 'Display'
        when 'Facebook' then 'Paid Social'
        when 'Email' then 'Email'
        when 'Organic' then 'Organic'
        else 'Other'
    end as acquisition_channel,
    date(created_at) as signup_date
from {{ source('store', 'users') }}
