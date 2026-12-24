{# Last day that is reported on: today minus the settling window (see settle_days in dbt_project.yml). #}
{% macro last_settled_day() -%}
    date_sub(current_date(), interval {{ var('settle_days') }} day)
{%- endmacro %}
