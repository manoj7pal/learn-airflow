# dbt Semantic Layer demo

A small e-commerce project for teaching the dbt Semantic Layer from basic
concepts through advanced MetricFlow metrics. It uses local CSV seeds and
DuckDB, so no cloud warehouse is required.

The full lesson is in
[SEMANTIC_LAYER_GUIDE.md](SEMANTIC_LAYER_GUIDE.md).

## Quick start (PowerShell)

This project uses the dbt v1.12+ semantic YAML specification.

```powershell
cd projects\dbt-semantic-layer-airflow\dbt-semantic-layer-demo
uv venv --python 3.12 .venv
uv pip install --python .venv\Scripts\python.exe -r requirements.txt
.\.venv\Scripts\Activate.ps1

$env:DBT_PROFILES_DIR = "."
dbt debug
dbt seed
dbt build
mf validate-configs
mf list metrics
```

Try a few queries:

```powershell
mf query --metrics net_revenue,completed_orders
mf query --metrics net_revenue --group-by metric_time__month
mf query --metrics net_revenue --group-by customer__country
mf query --metrics average_order_value,gross_margin --group-by order__sales_channel
mf query --metrics rolling_7_day_revenue --group-by metric_time --start-time 2025-01-01 --end-time 2025-03-10
```

The command prefix is `mf` for local, self-hosted MetricFlow. In dbt
Platform, equivalent commands use `dbt sl`.

## Project layout

```text
seeds/                  Demo source data
models/staging/         Type casting and cleanup
models/marts/           Customer, order, and event models
models/utilities/       Daily time spine
models/marts/_semantic_models.yml
                        Entities, dimensions, and simple metrics
models/marts/_advanced_metrics.yml
                        Ratio, derived, cumulative, offset, and conversion metrics
SEMANTIC_LAYER_GUIDE.md Lesson and interview questions
```
