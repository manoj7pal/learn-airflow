select
    cast(customer_id as integer) as customer_id,
    cast(customer_name as varchar) as customer_name,
    lower(cast(email as varchar)) as email,
    cast(created_at as timestamp) as created_at,
    upper(cast(country as varchar)) as country,
    lower(cast(customer_tier as varchar)) as customer_tier,
    lower(cast(acquisition_channel as varchar)) as acquisition_channel
from {{ ref('raw_customers') }}
