-- One row per period and ad campaign: spend and delivery, with CPC and CTR.
select
    p.period,
    p.period_sort,
    f.platform,
    f.channel,
    f.campaign_name,
    round(sum(f.spend), 2) as ad_spend,
    sum(f.clicks) as clicks,
    sum(f.impressions) as impressions,
    round(safe_divide(sum(f.spend), sum(f.clicks)), 2) as cpc,
    round(safe_divide(sum(f.clicks), sum(f.impressions)), 4) as ctr
from {{ ref('rpt_periods') }} p
join {{ ref('fct_campaign_daily') }} f on f.report_date between p.start_date and p.end_date
group by 1, 2, 3, 4, 5
