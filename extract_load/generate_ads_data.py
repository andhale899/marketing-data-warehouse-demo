"""Extract-load step: synthetic Google Ads and Meta Ads data into BigQuery.

No public ad-spend dataset exists, so this script stands in for the two ad
platform connectors a real store would have. It reads daily revenue per
acquisition channel from the store data, then derives campaign spend, clicks
and impressions from fixed campaign profiles (target ROAS, CPC, CTR) with
seeded noise, so the same sales history always produces the same ad numbers.

Tables are written in each platform's own shape (cost_micros for Google,
spend for Meta), so the dbt staging layer has real cleaning work to do.
"""
import os
import random
from collections import defaultdict
from datetime import timedelta

from google.cloud import bigquery

PROJECT = os.environ["GCP_PROJECT"]
RAW_DATASET = os.environ.get("RAW_DATASET", "raw_ads")
STORE = "bigquery-public-data.thelook_ecommerce"
HISTORY_DAYS = 780  # covers the 24 complete months on the trend charts

# channel -> campaigns: (id, name, type/objective, share of channel, target ROAS, CPC, CTR)
GOOGLE_CAMPAIGNS = {
    "Search": [
        (101, "Search | Brand", "SEARCH", 0.25, 9.0, 0.45, 0.120),
        (102, "Search | Non-Brand | Apparel", "SEARCH", 0.40, 3.2, 1.10, 0.045),
        (103, "Shopping | All Products", "SHOPPING", 0.35, 4.5, 0.60, 0.012),
    ],
    "Display": [
        (104, "Display | Remarketing", "DISPLAY", 1.00, 2.4, 0.35, 0.004),
    ],
}
META_CAMPAIGNS = {
    "Facebook": [
        ("201", "Prospecting | Lookalike", "OUTCOME_SALES", 0.50, 1.9, 0.90, 0.011),
        ("202", "Retargeting | Cart Abandoners", "OUTCOME_SALES", 0.30, 4.2, 0.70, 0.019),
        ("203", "Advantage+ Shopping", "OUTCOME_SALES", 0.20, 2.8, 0.80, 0.014),
    ],
}
WEEKDAY_FACTOR = [1.00, 0.97, 0.98, 1.00, 1.06, 1.12, 1.08]  # Mon..Sun

REVENUE_SQL = f"""
select date(o.created_at) as day, u.traffic_source as channel, sum(oi.sale_price) as revenue
from `{STORE}.order_items` oi
join `{STORE}.orders` o using (order_id)
join `{STORE}.users` u on u.id = oi.user_id
where oi.status not in ('Cancelled', 'Returned')
  and date(o.created_at) between date_sub(current_date(), interval {HISTORY_DAYS + 7} day)
                              and date_sub(current_date(), interval 1 day)
group by 1, 2
"""


def campaign_rows(revenue, campaigns_by_channel):
    """Yield (day, campaign tuple, spend, clicks, impressions, conversions)."""
    days = sorted({d for d, _ in revenue})
    for channel, campaigns in campaigns_by_channel.items():
        for day in days[7:]:
            window = [revenue.get((day - timedelta(days=i), channel), 0.0) for i in range(1, 8)]
            base = sum(window) / 7.0
            for camp in campaigns:
                cid, _, _, share, roas, cpc, ctr = camp
                rng = random.Random(f"{day.isoformat()}|{cid}")
                spend = base * share / roas * rng.uniform(0.85, 1.15) * WEEKDAY_FACTOR[day.weekday()]
                spend = round(max(spend, 1.0), 2)
                clicks = max(int(spend / (cpc * rng.uniform(0.9, 1.1))), 1)
                impressions = max(int(clicks / (ctr * rng.uniform(0.9, 1.1))), clicks)
                conversions = round(clicks * rng.uniform(0.015, 0.035), 1)
                yield day, camp, spend, clicks, impressions, conversions


def replace_table(client, name, schema, rows):
    table_id = f"{PROJECT}.{RAW_DATASET}.{name}"
    # Drop and recreate so the sandbox's 60-day table expiry restarts on every run.
    client.delete_table(table_id, not_found_ok=True)
    job = client.load_table_from_json(
        rows, table_id, job_config=bigquery.LoadJobConfig(schema=schema, write_disposition="WRITE_TRUNCATE")
    )
    job.result()
    print(f"loaded {len(rows):,} rows into {table_id}")


def main():
    client = bigquery.Client(project=PROJECT)
    dataset = bigquery.Dataset(f"{PROJECT}.{RAW_DATASET}")
    dataset.location = "US"
    client.create_dataset(dataset, exists_ok=True)

    revenue = defaultdict(float)
    for row in client.query(REVENUE_SQL).result():
        revenue[(row.day, row.channel)] = float(row.revenue)

    google = [
        {
            "segments_date": day.isoformat(),
            "campaign_id": camp[0],
            "campaign_name": camp[1],
            "advertising_channel_type": camp[2],
            "impressions": impressions,
            "clicks": clicks,
            "cost_micros": int(spend * 1_000_000),
            "conversions": conversions,
        }
        for day, camp, spend, clicks, impressions, conversions in campaign_rows(revenue, GOOGLE_CAMPAIGNS)
    ]
    meta = [
        {
            "date_start": day.isoformat(),
            "campaign_id": camp[0],
            "campaign_name": camp[1],
            "objective": camp[2],
            "impressions": impressions,
            "inline_link_clicks": clicks,
            "spend": spend,
            "purchases": int(conversions),
        }
        for day, camp, spend, clicks, impressions, conversions in campaign_rows(revenue, META_CAMPAIGNS)
    ]

    F = bigquery.SchemaField
    replace_table(client, "google_ads_campaign_stats", [
        F("segments_date", "DATE"), F("campaign_id", "INT64"), F("campaign_name", "STRING"),
        F("advertising_channel_type", "STRING"), F("impressions", "INT64"), F("clicks", "INT64"),
        F("cost_micros", "INT64"), F("conversions", "FLOAT64"),
    ], google)
    replace_table(client, "meta_ads_insights", [
        F("date_start", "DATE"), F("campaign_id", "STRING"), F("campaign_name", "STRING"),
        F("objective", "STRING"), F("impressions", "INT64"), F("inline_link_clicks", "INT64"),
        F("spend", "FLOAT64"), F("purchases", "INT64"),
    ], meta)


if __name__ == "__main__":
    main()
