{% macro properties(temporary) %}
  {%- set _properties = config.get('properties', {}) -%}
  {%- set table_format = config.get('table_format') -%}
  {%- set file_format = config.get('file_format') -%}
  {%- set bucket_name = var('bucket_name') -%}
  {%- set target_name = model.config.get('alias', model.name) -%}


  {%- if file_format -%}
    {%- if _properties -%}
      {%- if _properties.format -%}
        {% set msg %}
          You can specify either 'file_format' or 'properties.format' configurations, but not both.
        {% endset %}
        {% do exceptions.raise_compiler_error(msg) %}
      {%- else -%}
        {%- do _properties.update({'format': "'" ~ file_format ~ "'"}) -%}
      {%- endif -%}
    {%- else -%}
      {%- set _properties = {'format': "'" ~ file_format ~ "'"} -%}
    {%- endif -%}
  {%- endif -%}

  {%- if table_format -%}
    {%- if _properties -%}
      {%- if _properties.type -%}
        {% set msg %}
          You can specify either 'table_format' or 'properties.type' configurations, but not both.
        {% endset %}
        {% do exceptions.raise_compiler_error(msg) %}
      {%- else -%}
        {%- do _properties.update({'type': "'" ~ table_format ~ "'"}) -%}
      {%- endif -%}
    {%- else -%}
      {%- set _properties = {'type': "'" ~ table_format ~ "'"} -%}
    {%- endif -%}
  {%- endif -%}

  {%- if _properties or (target_name and not temporary) -%}
    WITH (
      {%- for key, value in _properties.items() -%}
        {{ key }} = {{ value }},
      {%- endfor -%}
      {%- if target_name and not temporary -%}
        location = 's3a://{{ bucket_name }}/{{ schema }}/{{ target_name }}'
      {%- endif -%}
      )
  {%- endif -%}
{%- endmacro -%}

{% macro trino__create_table_as(temporary, relation, sql, replace=False) -%}
  {%- set temp_table = True if temporary or modules.re.match('.*__tmp_\d+|.*__dbt_tmp', relation.identifier) else False -%}

  {%- if replace or temp_table -%}
    {%- set or_replace = ' or replace' -%}
  {%- else -%}
    {%- set or_replace = '' -%}
  {%- endif -%}

  {%- set contract_config = config.get('contract') -%}
  {%- if contract_config.enforced -%}

  create{{ or_replace }} table
    {{ relation }}
    {{ get_table_columns_and_constraints() }}
    {{ get_assert_columns_equivalent(sql) }}
    {%- set sql = get_select_subquery(sql) %}
    {{ comment(model.get('description')) }}
    {{ properties(temp_table) }}
  ;

  insert into {{ relation }}
    (
      {{ sql }}
    )
  ;

  {%- else %}

    create{{ or_replace }} table {{ relation }}
      {{ comment(model.get('description')) }}
      {{ properties(temp_table) }}
    as (
      {{ sql }}
    );

   {%- endif %}
{% endmacro %}
