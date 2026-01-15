with customer as (
    select
        custkey,
        name as customer_name,
        address as customer_address,
        nationkey,
        phone,
        acctbal,
        mktsegment,
        comment as customer_comment
    from {{ source('tpch', 'customer') }}
),
orders as (
    select
        orderkey,
        custkey,
        orderstatus,
        totalprice,
        orderdate,
        orderpriority,
        clerk,
        shippriority,
        comment as order_comment
    from {{ source('tpch', 'orders') }}
),
lineitem as (
    select
        orderkey,
        partkey,
        suppkey,
        linenumber,
        quantity,
        extendedprice,
        discount,
        tax,
        returnflag,
        linestatus,
        shipdate,
        commitdate,
        receiptdate,
        shipinstruct,
        shipmode,
        comment as line_comment
    from {{ source('tpch', 'lineitem') }}
),
nation as (
    select
        nationkey,
        name as nation_name,
        regionkey,
        comment as nation_comment
    from {{ source('tpch', 'nation') }}
),
region as (
    select
        regionkey,
        name as region_name,
        comment as region_comment
    from {{ source('tpch', 'region') }}
),

f_lineitem as (
    select
        l.orderkey,
        l.linenumber,
        l.quantity,
        l.extendedprice,
        l.discount,
        l.tax,
        l.extendedprice as gross_amount,
        (l.extendedprice * l.discount) as discount_amount,
        (l.extendedprice * l.tax) as tax_amount,
        (l.extendedprice * (1 - l.discount)) as net_amount_excl_tax,
        (l.extendedprice * (1 - l.discount) * (1 + l.tax)) as net_amount_incl_tax
    from lineitem l
),
fact_orders as (
    select
        o.orderkey,
        o.custkey,
        o.orderstatus,
        o.totalprice,
        o.orderdate,
        o.orderpriority,
        o.clerk,
        o.shippriority,
        f.gross_amount,
        f.discount_amount,
        f.tax_amount,
        f.net_amount_excl_tax,
        f.net_amount_incl_tax,
        f.quantity
    from orders o
    join f_lineitem f
      on o.orderkey = f.orderkey
),
dim_customer as (
    select
        c.custkey,
        c.customer_name,
        c.customer_address,
        c.phone,
        c.acctbal,
        c.mktsegment,
        n.nation_name,
        r.region_name
    from customer c
    left join nation n
      on c.nationkey = n.nationkey
    left join region r
      on n.regionkey = r.regionkey
),
agg_customer_orders as (
    select
        fo.custkey,
        dc.customer_name,
        dc.mktsegment,
        dc.nation_name,
        dc.region_name,
        min(fo.orderdate) as first_order_date,
        max(fo.orderdate) as last_order_date,
        count(distinct fo.orderkey) as orders_count,
        count(*) as lineitems_count,
        sum(fo.quantity) as total_quantity,
        sum(fo.gross_amount) as gross_sales,
        sum(fo.discount_amount) as total_discount,
        sum(fo.tax_amount) as total_tax,
        sum(fo.net_amount_excl_tax) as net_sales_excl_tax,
        sum(fo.net_amount_incl_tax) as net_sales_incl_tax,
        avg(fo.totalprice) as avg_order_totalprice
    from fact_orders fo
    left join dim_customer dc
      on fo.custkey = dc.custkey
    group by
        fo.custkey,
        dc.customer_name,
        dc.mktsegment,
        dc.nation_name,
        dc.region_name
),
agg_by_status_date as (
    select
        fo.custkey,
        fo.orderstatus,
        date_trunc('month', fo.orderdate) as order_month,
        sum(fo.net_amount_incl_tax) as net_sales_incl_tax_month,
        count(distinct fo.orderkey) as orders_count_month
    from fact_orders fo
    group by
        fo.custkey,
        fo.orderstatus,
        date_trunc('month', fo.orderdate)
)
select
    aco.custkey as custkey,
    aco.customer_name as customer_name,
    aco.mktsegment as mktsegment,
    aco.nation_name as nation_name,
    aco.region_name as region_name,
    aco.first_order_date as first_order_date,
    aco.last_order_date as last_order_date,
    aco.orders_count as orders_count,
    aco.lineitems_count as lineitems_count,
    aco.total_quantity as total_quantity,
    aco.gross_sales as gross_sales,
    aco.total_discount as total_discount,
    aco.total_tax as total_tax,
    aco.net_sales_excl_tax as net_sales_excl_tax,
    aco.net_sales_incl_tax as net_sales_incl_tax,
    aco.avg_order_totalprice as avg_order_totalprice,
    absd.orderstatus as orderstatus,
    absd.order_month as order_month,
    absd.net_sales_incl_tax_month as net_sales_incl_tax_month,
    absd.orders_count_month as orders_count_month
from agg_customer_orders aco
left join agg_by_status_date absd
  on aco.custkey = absd.custkey
