select
    order_id,
    customer_id,
    ordered_at,
    order_status,
    sales_channel,
    payment_method,
    gross_amount,
    discount_amount,
    gross_amount - discount_amount as net_amount,
    product_cost,
    case when order_status = 'completed' then gross_amount else 0 end
        as recognized_gross_amount,
    case when order_status = 'completed' then discount_amount else 0 end
        as recognized_discount_amount,
    case when order_status = 'completed' then gross_amount - discount_amount else 0 end
        as recognized_net_amount,
    case when order_status = 'completed' then product_cost else 0 end
        as recognized_product_cost,
    case when order_status = 'completed' then order_id end as completed_order_id,
    case when order_status = 'completed' then 1 else 0 end as is_completed_order
from {{ ref('stg_orders') }}
