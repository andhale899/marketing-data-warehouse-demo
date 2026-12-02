#!/usr/bin/env bash
# One-time setup: lets this repo's GitHub Actions log in to Google Cloud without a key file
# (Workload Identity Federation). Run in Cloud Shell. Safe to re-run.
set -uo pipefail
P="${GCP_PROJECT:-analytics-demos-516521}"
R="${GITHUB_REPO:-andhale899/marketing-data-warehouse-demo}"
SA="gh-refresh@${P}.iam.gserviceaccount.com"

gcloud config set project "$P" -q
gcloud services enable iam.googleapis.com iamcredentials.googleapis.com sts.googleapis.com bigquery.googleapis.com

gcloud iam service-accounts describe "$SA" >/dev/null 2>&1 || \
  gcloud iam service-accounts create gh-refresh --display-name="GitHub daily refresh"

# Least privilege: run queries and write tables in this project, nothing else.
for role in roles/bigquery.jobUser roles/bigquery.dataEditor; do
  gcloud projects add-iam-policy-binding "$P" --member="serviceAccount:$SA" --role="$role" --condition=None -q >/dev/null
done

gcloud iam workload-identity-pools describe github --location=global >/dev/null 2>&1 || \
  gcloud iam workload-identity-pools create github --location=global --display-name=GitHub

# Only tokens issued to this exact repository are accepted.
gcloud iam workload-identity-pools providers describe repo --location=global --workload-identity-pool=github >/dev/null 2>&1 || \
  gcloud iam workload-identity-pools providers create-oidc repo --location=global --workload-identity-pool=github \
    --issuer-uri=https://token.actions.githubusercontent.com \
    --attribute-mapping=google.subject=assertion.sub,attribute.repository=assertion.repository \
    --attribute-condition="assertion.repository=='${R}'"

PN=$(gcloud projects describe "$P" --format='value(projectNumber)')
gcloud iam service-accounts add-iam-policy-binding "$SA" --role=roles/iam.workloadIdentityUser \
  --member="principalSet://iam.googleapis.com/projects/${PN}/locations/global/workloadIdentityPools/github/attribute.repository/${R}" -q >/dev/null

echo
echo "Set these as GitHub repository variables (Settings > Secrets and variables > Actions > Variables):"
echo "GCP_PROJECT          $P"
echo "GCP_SERVICE_ACCOUNT  $SA"
echo "GCP_WIF_PROVIDER     projects/${PN}/locations/global/workloadIdentityPools/github/providers/repo"
echo WIFDONE
