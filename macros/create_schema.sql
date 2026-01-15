{% macro trino__create_schema(relation) -%}
  {%- call statement('create_schema') -%}
  {%- set bucket_name = var('bucket_name') -%}
    create schema if not exists {{ relation.without_identifier() }}
    with (
        location = 's3a://{{ bucket_name }}/{{ relation.schema }}'
    )
  {% endcall %}
{% endmacro %}
