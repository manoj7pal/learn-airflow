select
    event_id as purchase_event_id,
    customer_id,
    session_id,
    occurred_at,
    device_type,
    traffic_source
from {{ ref('stg_events') }}
where event_name = 'purchase'
