select
    cast(order_id as integer) as order_id,
    cast(customer_id as integer) as customer_id,
    cast(ordered_at as timestamp) as ordered_at,
    lower(cast(order_status as varchar)) as order_status,
    lower(cast(sales_channel as varchar)) as sales_channel,
    lower(cast(payment_method as varchar)) as payment_method,
    cast(gross_amount as decimal(18, 2)) as gross_amount,
    cast(discount_amount as decimal(18, 2)) as discount_amount,
    cast(product_cost as decimal(18, 2)) as product_cost
from {{ ref('raw_orders') }}
