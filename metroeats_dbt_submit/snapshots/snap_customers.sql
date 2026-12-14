{% snapshot snap_customers %}

{#  SCD Type 2 history for the customers dimension.
    Check strategy: the source has no reliable updated_at column, so dbt
    compares the tracked columns and opens a new version when one changes.
    updated_at only supplies the change date (the date of the extract).  #}
{{
    config(
        target_schema='snapshots',
        unique_key='customer_id',
        strategy='check',
        check_cols=['zip', 'city', 'state', 'loyalty_tier'],
        updated_at='extracted_at'
    )
}}

select
    customer_id,
    zip,
    city,
    state,
    loyalty_tier,
    extracted_at
from {{ ref('stg_customers') }}

{% endsnapshot %}
