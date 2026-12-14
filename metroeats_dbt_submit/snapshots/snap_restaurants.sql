{% snapshot snap_restaurants %}

{#  SCD Type 2 history for the restaurants dimension.
    Check strategy: the source has no reliable updated_at column, so dbt
    compares the tracked columns and opens a new version when one changes.
    updated_at only supplies the change date (the date of the extract).  #}
{{
    config(
        target_schema='snapshots',
        unique_key='restaurant_id',
        strategy='check',
        check_cols=['commission_rate', 'is_active'],
        updated_at='extracted_at'
    )
}}

select
    restaurant_id,
    commission_rate,
    is_active,
    extracted_at
from {{ ref('stg_restaurants') }}

{% endsnapshot %}
