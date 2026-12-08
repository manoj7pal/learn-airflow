select
    customer_id,
    customer_name,
    created_at,
    country,
    customer_tier,
    acquisition_channel
from {{ ref('stg_customers') }}
