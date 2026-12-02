-- One row per day and ad campaign, both platforms in one shape.
select
    spend_date as report_date,
    platform,
    channel,
    campaign_name,
    spend,
    clicks,
    impressions
from {{ ref('stg_ad_spend') }}
