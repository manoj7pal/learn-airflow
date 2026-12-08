select
    order_id,
    customer_id,
    ordered_at,
    sales_channel,
    payment_method
from {{ ref('fct_orders') }}
where order_status = 'completed'
