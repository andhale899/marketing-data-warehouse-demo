# Marketing data warehouse on BigQuery (demo)

A working copy of the setup I build for online stores: store sales and ad platform data land in
BigQuery every day, dbt turns them into tested reporting tables, and a Looker Studio dashboard
answers the questions owners actually ask.

**All data here is synthetic or public.** The store is a fictional fashion shop; no real company or
client data is used.

## What the business gets

- Revenue, orders, average order value and gross margin, every morning
- Spend vs. return per channel and per campaign: ROAS, cost per order, new customers won
- Where shoppers drop out between product view, cart and purchase
- Best-selling categories and brands, new vs. returning customers

## How it works

```
Store data (orders, products, customers, web events)   Google Ads + Meta Ads
  bigquery-public-data.thelook_ecommerce                 extract_load/generate_ads_data.py
                     \                                     /
                      +------ BigQuery (raw) -------------+
                                    |
                          dbt: staging -> marts (tested)
                                    |
                          Looker Studio dashboard
```

- **Sources.** Store data comes from Google's public `thelook_ecommerce` dataset, a synthetic shop
  that Google regenerates daily. No public ad-spend data exists, so `generate_ads_data.py` plays the
  part of the Google Ads and Meta Ads connectors: it derives believable campaign spend, clicks and
  impressions from each channel's sales, in each platform's own export format.
- **Modelling.** dbt staging views clean and rename; mart tables join sales, customers, products and
  spend. Uniqueness, null and accepted-value tests run on every build.
- **Schedule.** GitHub Actions runs once a day (`.github/workflows/daily-refresh.yml`), logs in to
  Google Cloud without any stored key (Workload Identity Federation), loads ad data and runs
  `dbt build`.
- **Cost.** Runs on the free BigQuery sandbox and free GitHub Actions minutes for public repos.

## Models

| Model | Grain | Used for |
|---|---|---|
| `fct_order_lines` | item sold | sales, products, customers, margin |
| `fct_channel_daily` | day x channel | spend, revenue, ROAS, new customers |
| `fct_campaign_daily` | day x campaign | campaign spend, clicks, CTR, CPC |
| `fct_funnel_daily` | day x channel x browser | product view -> cart -> purchase |

## Semantic layer

Every business metric is defined once in `dbt/models/semantic/_semantic_layer.yml` (dbt semantic models and metrics, read by MetricFlow): revenue, orders, gross margin, AOV, margin %, ad spend, ROAS, cost per order, cost per new customer, CPC, CTR, sessions and conversion rates. Ratios are declared as ratios, so they stay correct at any grain.

```bash
pip install dbt-metricflow
cd dbt && mf query --metrics revenue,roas,aov --group-by metric_time__month,channel
```

## Reporting layer

The dashboard reads small, ready-made tables in the `reporting` dataset. Periods (last 30 days, 90 days, 12 months) and ratios are calculated in the warehouse, so the BI tool only displays numbers and every tool shows the same figures.

| Model | Grain | Used for |
|---|---|---|
| `rpt_kpi_period` | period | headline numbers and change vs the previous period |
| `rpt_monthly` | month | trends of revenue, margin, spend, ROAS |
| `rpt_channel_period` | period x channel | channel comparison, ROAS, cost per order |
| `rpt_campaign_period` | period x campaign | campaign spend, CPC, CTR |
| `rpt_funnel_period` | period x funnel step | sessions -> product view -> cart -> purchase |
| `rpt_category_period` | period x category | sales, margin and return rate by category |
| `rpt_customer_period` | period x country x customer type | new vs returning, countries |

## Run it yourself

```bash
pip install -r requirements.txt
export GCP_PROJECT=your-project-id
gcloud auth application-default login
python extract_load/generate_ads_data.py
dbt build --project-dir dbt --profiles-dir dbt
```

Repository variables used by the workflow: `GCP_PROJECT`, `GCP_WIF_PROVIDER`, `GCP_SERVICE_ACCOUNT`.
