# dbt Semantic Layer demo

A small e-commerce project for teaching the dbt Semantic Layer from basic concepts through advanced MetricFlow metrics.
It uses local CSV seeds and DuckDB, so no cloud warehouse is required.

The full lesson is in [SEMANTIC_LAYER_GUIDE.md](SEMANTIC_LAYER_GUIDE.md).

> **Sandbox vs Airflow.** The steps below run the project on its own, without Docker, for quick experiments.
> They use a local `semantic_layer_demo.duckdb` file in this folder, which is **separate** from the warehouse Airflow builds.
> To query the metrics an Airflow run produced, use `mf` inside `astro dev bash` instead; see [airflow-dbt-cosmos](../airflow-dbt-cosmos/README.md#query-the-metrics-the-dag-built).

## Quick start (PowerShell)

This project uses the dbt v1.12+ semantic YAML specification.

You need [uv](https://docs.astral.sh/uv/getting-started/installation/) (`winget install -e --id astral-sh.uv`, or `brew install uv` on macOS).
It also downloads Python 3.12 for you.
See the [prerequisites](../README.md#prerequisites) for the full list.

```powershell
cd projects\dbt-semantic-layer-airflow\dbt-semantic-layer-demo
uv venv --python 3.12 .venv
uv pip install --python .venv\Scripts\python.exe -r requirements.txt
.\.venv\Scripts\Activate.ps1

dbt debug
dbt seed
dbt build
mf validate-configs
mf list metrics
```

**Not on Windows?** The commands above are for PowerShell.
On macOS or Linux, use the equivalents below; everything else (`dbt`, `mf`) is the same.

| Step | Windows (PowerShell) | macOS / Linux (bash, zsh) |
|------|----------------------|---------------------------|
| Go to the project | `cd projects\dbt-semantic-layer-airflow\dbt-semantic-layer-demo` | `cd projects/dbt-semantic-layer-airflow/dbt-semantic-layer-demo` |
| Install packages | `uv pip install --python .venv\Scripts\python.exe -r requirements.txt` | `uv pip install --python .venv/bin/python -r requirements.txt` |
| Activate the venv | `.\.venv\Scripts\Activate.ps1` | `source .venv/bin/activate` |

**Run `dbt` and `mf` from this folder.** dbt finds its connection settings in the `profiles.yml` here, so there's nothing else to configure.
In a new terminal, `cd` back here and activate the venv again.
If dbt says `Could not find profile named 'dbt_semantic_layer_demo'`, you're in the wrong folder.

> **"Running scripts is disabled on this system"?** (Windows only) PowerShell blocks `Activate.ps1` by default.
> Allow local scripts for your user once, then run the activate line again:
>
> ```powershell
> Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
> ```
>
> To allow it for the current window only, use `-Scope Process -ExecutionPolicy Bypass` instead.

Try a few queries:

```powershell
mf query --metrics net_revenue,completed_orders
mf query --metrics net_revenue --group-by metric_time__month
mf query --metrics net_revenue --group-by customer__country
mf query --metrics average_order_value,gross_margin --group-by order__sales_channel
mf query --metrics rolling_7_day_revenue --group-by metric_time --start-time 2025-01-01 --end-time 2025-03-10
```

The command prefix is `mf` for local, self-hosted MetricFlow.
In dbt Platform, equivalent commands use `dbt sl`.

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
