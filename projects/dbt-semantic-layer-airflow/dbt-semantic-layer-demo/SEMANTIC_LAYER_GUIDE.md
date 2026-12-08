# Learning the dbt Semantic Layer: basic to advanced

## 1. What this project teaches

An organization often calculates the same KPI differently in SQL queries,
dashboards, notebooks, and applications. The dbt Semantic Layer moves the
business definition into version-controlled metadata and lets MetricFlow
generate the required SQL.

This project answers four questions:

1. **What does the data mean?** Semantic models describe model grain.
2. **How can models join safely?** Entities form a semantic graph.
3. **How should a KPI be calculated?** Metrics provide reusable definitions.
4. **How can users slice a KPI?** Dimensions define valid groupings.

This is not a replacement for dimensional modeling. Clean fact and dimension
models still come first; the Semantic Layer describes how they should be used.

> The YAML in this project uses the dbt v1.12+ specification. Older tutorials
> may use top-level `semantic_models`, `measures`, or other legacy syntax.

## 2. Business scenario and data

The demo represents a small e-commerce company:

- `dim_customers`: one row per registered customer.
- `fct_orders`: one row per submitted order.
- `fct_events`: one row per product event.
- `fct_completed_orders`, `fct_sessions`, and `fct_purchases`: event-shaped
  subsets used as valid conversion inputs.
- `time_spine_daily`: one row per calendar day.

The raw inputs are CSV seeds, while staging models normalize types and text.
The marts contain intentionally simple business logic. For example, only
completed orders contribute recognized revenue and cost.

Data flows through the project as follows:

```text
CSV seeds
   |
   +-- stg_customers --> dim_customers --+
   +-- stg_orders ----> order facts -----+--> semantic graph --> metrics
   +-- stg_events ----> event facts -----+
                                           ^
time_spine_daily ---------------------------+
```

Run the project:

```powershell
cd projects\dbt-semantic-layer-airflow\dbt-semantic-layer-demo
uv venv --python 3.12 .venv
uv pip install --python .venv\Scripts\python.exe -r requirements.txt
.\.venv\Scripts\Activate.ps1
$env:DBT_PROFILES_DIR = "."

dbt seed
dbt build
mf validate-configs
```

`dbt build` builds and tests the physical models. `mf validate-configs`
performs Semantic Layer parsing and semantic validation. Both matter.

## 3. Level 1: start with model grain

Before writing semantic YAML, state each model's grain in one sentence:

- Customers: one row per `customer_id`.
- Orders: one row per `order_id`.
- Events: one row per `event_id`.

Grain determines whether a key is unique, which aggregations are valid, and
whether a join can create fanout. If the grain is unclear, the semantic model
will encode ambiguity rather than solve it.

The dbt tests prove the assumptions used by the semantic graph:

```powershell
dbt test
```

Examples in this project include uniqueness of primary keys, non-null foreign
keys, accepted order statuses, and customer relationships.

## 4. Level 2: semantic models

A semantic model is metadata attached to a dbt model. In the current spec,
the semantic configuration lives within the model's YAML entry:

```yaml
models:
  - name: fct_orders
    semantic_model:
      enabled: true
      name: orders
    agg_time_dimension: ordered_at
```

Important properties:

- `name`: the physical dbt model.
- `semantic_model.name`: the logical node name; it defaults to the model name.
- `agg_time_dimension`: the default time dimension used by its metrics.
- `columns`: where entities and dimensions are declared.
- `metrics`: simple metrics owned by that semantic model.

One dbt model can define one semantic model in this specification.

## 5. Level 3: entities build the join graph

Entities identify real-world objects and tell MetricFlow how semantic models
relate.

This project defines:

```text
customers.customer (primary)
        |
        +---- orders.customer (foreign)
        |
        +---- events.customer (foreign)

orders.order (primary)
events.event (primary)
```

Entity types:

- `primary`: exactly one row for each entity in this model.
- `unique`: unique in this model, but not the model's primary grain.
- `foreign`: may repeat and points to an entity represented elsewhere.
- `natural`: an entity expression used when primary/foreign uniqueness
  semantics do not fit.

The shared `customer` entity is why MetricFlow can calculate order revenue by
a customer dimension without copying `country` into `fct_orders`:

```powershell
mf query --metrics net_revenue --group-by customer__country
```

The `customer__country` syntax means "the `country` dimension reached through
the `customer` entity."

### Why entity correctness matters

Declaring a repeating key as `primary` can produce wrong joins or validation
errors. YAML is not proof of uniqueness, so back entity declarations with dbt
tests and warehouse constraints where available.

## 6. Level 4: dimensions describe how to slice metrics

The project uses two kinds of dimensions:

- **Categorical:** `country`, `customer_tier`, `sales_channel`,
  `payment_method`, and `device_type`.
- **Time:** `customer_created_at`, `ordered_at`, and `occurred_at`.

A time dimension also declares its smallest supported granularity:

```yaml
- name: ordered_at
  granularity: day
  dimension:
    type: time
```

Example queries:

```powershell
# Time grain
mf query --metrics net_revenue --group-by metric_time__month

# Local order dimension
mf query --metrics net_revenue --group-by order__sales_channel

# Dimension reached through the customer entity
mf query --metrics net_revenue --group-by customer__customer_tier
```

`metric_time` is MetricFlow's common time dimension. It maps to the appropriate
aggregation time dimension for each requested metric.

## 7. Level 5: simple metrics

Simple metrics aggregate an expression from one semantic model. The six common
questions are:

1. What is being aggregated?
2. Which aggregation is used?
3. At what model grain?
4. Which rows count?
5. What is the default time dimension?
6. What should happen when no rows exist?

Example:

```yaml
- name: net_revenue
  type: simple
  agg: sum
  expr: recognized_net_amount
  fill_nulls_with: 0
```

The project includes:

- Counts: `orders`, `customers`, and `events`.
- Filtered count: `completed_orders`.
- Event counts: `sessions` and `purchases` use dedicated one-row-per-event
  facts so they are valid conversion inputs.
- Sums: `net_revenue`, `gross_revenue`, and `total_product_cost`.
- Distinct count: `ordering_customers`.

Business row eligibility is made explicit in `fct_orders.sql`: revenue fields
are zero unless an order is completed. This keeps recognition rules reusable
and testable. Another valid design is a metric filter; choose one convention
and document it.

Inspect the catalog:

```powershell
mf list metrics
mf list dimensions --metrics net_revenue
mf list entities --metrics net_revenue
```

With the included seed data, useful smoke-check totals are:

- Completed orders: `12`
- Net revenue: `1845.00`
- Average order value: `153.75`
- Gross profit: `785.00`
- Sessions: `14`
- Purchase events: `10`

## 8. Level 6: advanced metric types

Advanced metrics are in `models/marts/_advanced_metrics.yml`.

### 8.1 Ratio metrics

A ratio divides one metric by another:

```yaml
- name: average_order_value
  type: ratio
  numerator: net_revenue
  denominator: completed_orders
```

Examples include:

- `average_order_value`
- `discount_rate`
- `gross_margin`
- `orders_per_registered_customer`

MetricFlow performs each aggregation before division. That is materially
different from calculating a row-level ratio and averaging it.

`mobile_revenue_share` demonstrates a filtered numerator:

```yaml
numerator:
  name: net_revenue
  filter: "{{ Dimension('order__sales_channel') }} = 'mobile'"
denominator: net_revenue
```

### 8.2 Derived metrics

A derived metric combines other metrics with an expression:

```yaml
- name: gross_profit
  type: derived
  expr: net_revenue - total_product_cost
  input_metrics:
    - name: net_revenue
    - name: total_product_cost
```

Use derived metrics when each input is independently meaningful. Keep raw
warehouse-specific expressions in dbt models or simple metrics.

### 8.3 Cumulative metrics

Cumulative metrics calculate rolling or period-to-date values:

- `rolling_7_day_revenue` uses `window: 7 days`.
- `month_to_date_revenue` uses `grain_to_date: month`.

They require a time spine so dates with no fact rows can still participate:

```powershell
mf query --metrics rolling_7_day_revenue --group-by metric_time --start-time 2025-01-01 --end-time 2025-03-10
mf query --metrics month_to_date_revenue --group-by metric_time --start-time 2025-01-01 --end-time 2025-03-10
```

`window` and `grain_to_date` are alternatives; do not set both on one metric.

### 8.4 Metric offsets

`month_over_month_revenue_growth` references `net_revenue` twice. One input is
offset by one month and receives an alias:

```yaml
expr: (net_revenue - previous_month_revenue) / nullif(previous_month_revenue, 0)
input_metrics:
  - name: net_revenue
  - name: net_revenue
    alias: previous_month_revenue
    offset_window: 1 month
```

Query it at a compatible grain:

```powershell
mf query --metrics month_over_month_revenue_growth --group-by metric_time__month
```

The `nullif` protects against division by zero.

### 8.5 Conversion metrics

A conversion metric asks whether a base event is followed by a conversion
event for the same entity within a window. This is not merely a ratio of two
totals; MetricFlow performs an entity-aware time join.

This project provides:

- `session_to_purchase_rate`: session followed by purchase within seven days.
- `signup_to_order_rate`: customer signup followed by completed order within
  fourteen days, spanning the customer and order semantic models.

```powershell
mf query --metrics session_to_purchase_rate --group-by metric_time__month
mf query --metrics signup_to_order_rate --group-by customer__acquisition_channel
```

Conversion results depend on event timestamps, entity quality, repeated base
events, and the exact window. Explain those semantics to consumers.

## 9. Level 7: the time spine

`time_spine_daily` contains one row per date and is configured with:

```yaml
time_spine:
  standard_granularity_column: date_day
columns:
  - name: date_day
    granularity: day
```

MetricFlow uses a time spine for cumulative metrics, offsets, conversions,
slowly changing dimensions, and metrics explicitly joined to a time spine.

Production guidance:

- Cover the complete reporting range, including future planning dates.
- Keep time-spine ranges non-overlapping.
- Use a timestamp type compatible with your warehouse and declared grain.
- Add fiscal or custom granularities only when the business definition is
  stable.

## 10. Level 8: cross-model metrics and query planning

`orders_per_registered_customer` and `signup_to_order_rate` depend on metrics
from different semantic models. For this reason, they are declared in the
top-level `metrics:` list rather than under one physical model.

When a query requests:

```powershell
mf query --metrics net_revenue --group-by customer__country
```

MetricFlow conceptually:

1. Finds the semantic model owning `net_revenue`.
2. Finds a valid path from orders to the `customer` entity.
3. Finds `country` on the customer semantic model.
4. Generates the join and aggregation SQL.
5. Applies metric filters and requested time constraints.

Inspect generated SQL before optimizing:

```powershell
mf query --metrics net_revenue `
  --group-by customer__country `
  --explain
```

The exact generated SQL depends on the adapter.

## 11. Recommended learning exercises

1. Query `net_revenue` by month, channel, country, and tier.
2. Change one completed order to cancelled, rebuild, and explain which metrics
   change.
3. Add a categorical `is_premium_customer` dimension.
4. Add a simple `refunded_orders` metric using a modeled flag or metric filter.
5. Add a 30-day rolling revenue metric.
6. Create a `web_revenue_share` ratio.
7. Add a weekly revenue growth metric using `offset_window: 1 week`.
8. Add an hourly time spine and explain when it is needed.
9. Run a query with `--explain` and identify joins, groupings, and filters.
10. Introduce a duplicate customer row and observe which dbt test protects the
    semantic graph.

## 12. Production design checklist

- Write and test the grain of every semantic model.
- Use stable, shared entity names across models.
- Keep metric names unique, durable, and business-oriented.
- Define ownership, labels, descriptions, tags, and deprecation policy.
- Separate currency, timezone, tax, refund, and late-arriving-data rules.
- Test dimensions as well as numeric totals.
- Validate allowed join paths and guard against fanout.
- Compare Semantic Layer results with known finance or product control totals.
- Review generated SQL and warehouse cost for common query shapes.
- Treat metric changes like API changes: review, test, version, and communicate.
- Secure the underlying warehouse and Semantic Layer credentials.
- Monitor freshness, failed queries, query latency, and adoption.

## 13. Common mistakes

1. **Starting with YAML instead of grain.** Metadata cannot repair a poorly
   modeled fact table.
2. **Using the same entity name for different concepts.** Shared names create
   graph relationships.
3. **Calling a foreign key primary.** This misrepresents cardinality.
4. **Averaging row-level ratios.** Define numerator and denominator metrics,
   then use a ratio metric.
5. **Ignoring null and zero behavior.** Use `fill_nulls_with` and safe division
   deliberately.
6. **Missing a time spine.** Cumulative, offset, and conversion metrics need
   complete time semantics.
7. **Mixing legacy and current YAML.** Confirm the dbt/MetricFlow version.
8. **Duplicating the same KPI in every BI tool.** Point consumers to one
   governed metric definition.
9. **Assuming semantic validation proves data quality.** Run dbt data tests and
   reconcile control totals too.
10. **Ignoring generated SQL.** Correct definitions can still create expensive
    query plans.

## 14. Interview questions and expected discussion points

### Basic

1. **What problem does the dbt Semantic Layer solve?**  
   It centralizes governed metric definitions and exposes consistent results
   to multiple tools while MetricFlow generates SQL.

2. **What is the difference between a dbt model and a semantic model?**  
   A dbt model creates a warehouse relation; a semantic model adds business
   metadata such as entities, dimensions, default time, and metrics.

3. **Why must you know a model's grain first?**  
   Grain determines uniqueness, valid aggregations, cardinality, and fanout
   risk.

4. **What are entities, dimensions, and metrics?**  
   Entities identify business objects and joins, dimensions slice results, and
   metrics define governed calculations.

5. **What does `agg_time_dimension` do?**  
   It supplies the default time dimension for metrics in a semantic model.

6. **What is `metric_time`?**  
   It is MetricFlow's common query-time time dimension, mapped to each metric's
   aggregation time dimension.

7. **What is the difference between `primary` and `foreign` entities?**  
   A primary entity is unique at model grain; a foreign entity can repeat and
   links to that business object elsewhere.

8. **How do you validate this project?**  
   Use `dbt build` for models and data tests, then `mf validate-configs` for
   semantic validation.

### Intermediate

9. **Why is average order value a ratio metric instead of `avg(net_amount)`?**  
   The business definition is total recognized revenue divided by completed
   orders; averaging rows can diverge after joins or at different grains.

10. **How can revenue be grouped by customer country if country is absent from
    the order fact?**  
    MetricFlow follows the shared `customer` entity from orders to customers.

11. **What causes fanout, and how do you prevent it?**  
    Many-to-many or incorrectly declared joins duplicate fact rows. Use clear
    grain, correct entities, uniqueness tests, and reviewed join paths.

12. **When should logic live in SQL versus a metric?**  
    Row-level cleanup and warehouse-specific business fields usually belong in
    models; reusable aggregations and KPI composition belong in metrics.

13. **What is the difference between a simple and a derived metric?**  
    A simple metric aggregates a model expression; a derived metric combines
    one or more existing metrics.

14. **When is a ratio metric preferable to a derived division expression?**  
    A ratio clearly models numerator/denominator semantics and optional
    component filters. Derived metrics are better for broader formulas.

15. **Why does a cumulative metric need a time spine?**  
    Facts may have missing dates; the spine provides a complete calendar for
    rolling windows and period-to-date calculations.

16. **How would you model month-over-month growth?**  
    Reference the metric twice, alias an input with `offset_window: 1 month`,
    and safely divide the difference by the prior value.

17. **What is the difference between a conversion metric and a ratio metric?**  
    A conversion metric matches base and conversion events by entity and time
    window before aggregation; a ratio divides aggregated values.

18. **Why are some metrics in a top-level `metrics:` block?**  
    Advanced metrics that depend across semantic models need project-level
    scope rather than ownership by one model.

### Advanced and scenario-based

19. **Finance and marketing disagree about revenue. What do you do first?**  
    Document recognition rules, refunds, discounts, tax, currency, and timing;
    reconcile against control totals before encoding one governed definition.

20. **A metric is correct overall but doubles when grouped by a new dimension.
    What is the likely cause?**  
    A fanout-producing join or dimension model at a non-unique grain. Inspect
    generated SQL and test entity cardinality.

21. **How would you handle slowly changing customer tiers?**  
    Model effective time ranges and supported SCD semantics so an order uses
    the tier valid at order time, then test boundary and overlapping ranges.

22. **How do you safely change a widely used metric?**  
    Treat it as an API change: identify consumers, add reconciliation tests,
    consider a new version/name, communicate migration, and deprecate gradually.

23. **How would you test Semantic Layer correctness?**  
    Combine YAML validation, dbt grain/relationship tests, fixed-input metric
    assertions, control-total reconciliation, dimension slice tests, and
    generated-SQL review.

24. **A cumulative query is slow. What would you inspect?**  
    Generated SQL, time range, spine size, partition pruning, joins, warehouse
    clustering, requested grain, and whether pre-aggregation is appropriate.

25. **How should currency conversion be modeled?**  
    Preserve original amount/currency, join to effective-dated FX rates at a
    defined time and rate type, expose explicit converted metrics, and never
    sum mixed currencies.

26. **How do late-arriving facts affect cumulative and conversion metrics?**  
    Historical values can change after backfill. Define freshness, restatement
    windows, idempotent loads, and stakeholder expectations.

27. **What governance metadata would you add in production?**  
    Owner/group, descriptions, labels, tags, sensitivity classification,
    freshness expectations, certification status, and deprecation information.

28. **How would you investigate a Semantic Layer result that differs from a BI
    dashboard?**  
    Compare filters, timezone, grain, null handling, date range, metric version,
    and generated SQL; then reconcile from base rows upward.

29. **Can the Semantic Layer replace warehouse security? Why or why not?**  
    No. It governs definitions and access paths, but warehouse roles, row/column
    controls, credentials, and audit policies remain necessary.

30. **Design a semantic model for subscriptions. What must you clarify?**  
    Subscription and account grain, starts/cancellations/reactivations, plan
    history, effective dates, recurring revenue currency, snapshot versus event
    facts, and definitions of active, churn, expansion, and contraction.
