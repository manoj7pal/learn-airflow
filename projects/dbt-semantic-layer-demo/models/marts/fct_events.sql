select
    event_id,
    customer_id,
    session_id,
    occurred_at,
    event_name,
    device_type,
    traffic_source,
    case when event_name = 'session_started' then event_id end
        as session_start_event_id,
    case when event_name = 'purchase' then event_id end as purchase_event_id,
    case when event_name = 'session_started' then 1 else 0 end as is_session_start,
    case when event_name = 'purchase' then 1 else 0 end as is_purchase
from {{ ref('stg_events') }}
