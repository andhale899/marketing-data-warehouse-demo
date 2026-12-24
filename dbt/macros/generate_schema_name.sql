{# Use the configured schema name as is (staging, marts) instead of prefixing the target dataset. #}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        test_{{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
