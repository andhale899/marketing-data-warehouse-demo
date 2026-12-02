-- Calendar of days used by the semantic layer (MetricFlow) to line metrics up over time.
select date_day
from unnest(generate_date_array(date '2019-01-01', date_add(current_date(), interval 1 year))) as date_day
