select
    cast(event_id as integer) as event_id,
    cast(customer_id as integer) as customer_id,
    cast(session_id as varchar) as session_id,
    cast(occurred_at as timestamp) as occurred_at,
    lower(cast(event_name as varchar)) as event_name,
    lower(cast(device_type as varchar)) as device_type,
    lower(cast(traffic_source as varchar)) as traffic_source
from {{ ref('raw_events') }}
