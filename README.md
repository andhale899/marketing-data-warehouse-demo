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

## Run it yourself

```bash
pip install -r requirements.txt
export GCP_PROJECT=your-project-id
gcloud auth application-default login
python extract_load/generate_ads_data.py
dbt build --project-dir dbt --profiles-dir dbt
```

Repository variables used by the workflow: `GCP_PROJECT`, `GCP_WIF_PROVIDER`, `GCP_SERVICE_ACCOUNT`.
