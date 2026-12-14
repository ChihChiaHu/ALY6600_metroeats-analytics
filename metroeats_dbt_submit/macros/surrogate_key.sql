{# Hash the natural key columns into one stable surrogate key.
   A hash gives the same key on every rebuild. ROW_NUMBER could renumber
   the rows and silently change the keys. #}
{% macro surrogate_key(columns) -%}
    md5(concat_ws('|', {% for c in columns %}cast({{ c }} as varchar){% if not loop.last %}, {% endif %}{% endfor %}))
{%- endmacro %}
