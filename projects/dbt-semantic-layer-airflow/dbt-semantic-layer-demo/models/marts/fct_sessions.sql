select
    session_id,
    customer_id,
    occurred_at,
    device_type,
    traffic_source
from {{ ref('stg_events') }}
where event_name = 'session_started'
