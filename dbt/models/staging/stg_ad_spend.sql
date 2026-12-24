-- One shape for both ad platforms: day, platform, channel, campaign, spend, clicks, impressions.
select
    segments_date as spend_date,
    'Google Ads' as platform,
    if(advertising_channel_type = 'DISPLAY', 'Display', 'Paid Search') as channel,
    cast(campaign_id as string) as campaign_id,
    campaign_name,
    cost_micros / 1e6 as spend,
    clicks,
    impressions
from {{ source('ads', 'google_ads_campaign_stats') }}
where segments_date <= {{ last_settled_day() }}

union all

select
    date_start as spend_date,
    'Meta Ads' as platform,
    'Paid Social' as channel,
    campaign_id,
    campaign_name,
    spend,
    inline_link_clicks as clicks,
    impressions
from {{ source('ads', 'meta_ads_insights') }}
where date_start <= {{ last_settled_day() }}
