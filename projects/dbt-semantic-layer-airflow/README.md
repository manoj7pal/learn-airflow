# dbt Semantic Layer + Airflow

A dbt Semantic Layer, orchestrated by Apache Airflow with Astronomer Cosmos.
It runs on a laptop with DuckDB, and every piece is open source.

Ask three teams for last month's revenue and you may get three numbers, because each team wrote its own SQL.
A semantic layer defines each metric once, in code, and every tool asks for it by name.
This project shows how to build one with dbt and MetricFlow, and how to keep it fresh with Airflow.

![Define each metric once, serve it everywhere](airflow-dbt-cosmos/docs/diagrams/semantic-layer.excalidraw.svg)

## What's in the project

| Folder | What it is |
|--------|------------|
| [`dbt-semantic-layer-demo/`](dbt-semantic-layer-demo) | The dbt project: seeds, staging and mart models, plus semantic models and metrics |
| [`airflow-dbt-cosmos/`](airflow-dbt-cosmos) | An Astro CLI project: Airflow 3.3 runs the dbt project, one task per model |

The two folders must stay side by side.
Airflow mounts `../dbt-semantic-layer-demo` read-only, so there is one copy of the dbt project and the two never drift.

## Prerequisites

Install these once.
Open a new terminal afterwards so the commands are found.

| Tool | Needed for | Install (Windows) | Install (macOS) | Check |
|------|------------|-------------------|-----------------|-------|
| [Git](https://git-scm.com/downloads) | Getting the code | `winget install -e --id Git.Git` | `brew install git` | `git --version` |
| [uv](https://docs.astral.sh/uv/getting-started/installation/) | The dbt project's Python environment | `winget install -e --id astral-sh.uv` | `brew install uv` | `uv --version` |
| [Docker Desktop](https://www.docker.com/products/docker-desktop/) | Running Airflow | `winget install -e --id Docker.DockerDesktop` | `brew install --cask docker` | `docker info` |
| [Astro CLI](https://www.astronomer.io/docs/astro/cli/install-cli) | Starting Airflow locally | `winget install -e --id Astronomer.Astro` | `brew install astro` | `astro version` |

You don't need to install Python yourself: `uv` downloads Python 3.12 the first time you create the virtual environment.
If you already have Python, `pipx install uv` (or `pip install uv`) also works; if `uv` is then not recognized, your Python `Scripts` folder is not on PATH, so use winget or brew instead.
Airflow needs Docker Desktop running, about 4 GB of free RAM, and free ports 8080 and 5436.

Then get the code:

```powershell
git clone https://github.com/manoj7pal/learn-airflow.git
cd learn-airflow/projects/dbt-semantic-layer-airflow
```

## The learning path

Follow the steps in order.
Each one ends with a link to the next.

1. **[Run the dbt project on its own](#step-1-run-the-dbt-project-on-its-own-sandbox)** (below, about 5 minutes).
   Build the models and query metrics such as `net_revenue` by name.
2. **[Orchestrate it with Airflow](airflow-dbt-cosmos/README.md)** (about 15 minutes).
   Start Airflow, run the DAG that Cosmos generates, and query the metrics it built.
3. **[See the end goal: a metric catalog](#step-3-see-the-end-goal-a-metric-catalog)** (below, about 2 minutes).
   Browse every metric, its definition and its lineage back to the raw data, in dbt docs, and learn how to use a metric.
4. **Understand how it works.**
   - [Learning the dbt Semantic Layer](dbt-semantic-layer-demo/SEMANTIC_LAYER_GUIDE.md): entities, dimensions and all five metric types, from basic to advanced.
   - [Learning Airflow + dbt with Cosmos](airflow-dbt-cosmos/docs/README.md): how Cosmos turns models into tasks, with hands-on exercises.

## Step 1: Run the dbt project on its own (sandbox)

The sandbox is the dbt project on its own: dbt and MetricFlow run on your machine against a local DuckDB file. 
You only need [uv](#prerequisites). There is no Airflow here; it's the fastest way to experiment with models and metrics.

**1. One-time setup.** Create the virtual environment and install dbt and MetricFlow:

```powershell
cd dbt-semantic-layer-demo
uv venv --python 3.12 .venv
uv pip install --python .venv\Scripts\python.exe -r requirements.txt
```

**2. Every new terminal.** Go to the folder and activate the environment:

```powershell
cd dbt-semantic-layer-demo
.\.venv\Scripts\Activate.ps1
```

If PowerShell says "running scripts is disabled on this system", allow local scripts for your user once, then activate again:

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

**3. Build the models.** This loads the CSV seeds, runs every model and runs every test:

```powershell
dbt build
```

**4. Query metrics by name:**

```powershell
mf validate-configs
mf list metrics
mf query --metrics net_revenue,average_order_value --group-by order__sales_channel
```

You should see this (the rows may come in either order):

```text
order__sales_channel      net_revenue    average_order_value
----------------------  -------------  ---------------------
web                               985                140.714
mobile                            860                172
```

To experiment, edit a model or a metric in `dbt-semantic-layer-demo/models/`, run `dbt build` again, then query again.

| On macOS / Linux, use | Instead of |
|-----------------------|------------|
| `uv pip install --python .venv/bin/python -r requirements.txt` | `uv pip install --python .venv\Scripts\python.exe ...` |
| `source .venv/bin/activate` | `.\.venv\Scripts\Activate.ps1` |

Good to know:

- **Run `dbt` and `mf` from `dbt-semantic-layer-demo`.** dbt finds its connection settings in the `profiles.yml` there.
  If dbt says `Could not find profile named 'dbt_semantic_layer_demo'`, you're in the wrong folder.
- **Separate database.** The sandbox writes to `dbt-semantic-layer-demo/semantic_layer_demo.duckdb`, not to the Airflow warehouse, so it won't show what an Airflow run built.

**Next:** [Step 2, orchestrate it with Airflow](airflow-dbt-cosmos/README.md).

## Step 3: See the end goal, a metric catalog

This is what the project is for.
Every metric now has one definition, a description and a known source, and anyone can look them up.
dbt docs turns the project into a website that shows all of it.

From `dbt-semantic-layer-demo`, with the venv active (as in [Step 1](#step-1-run-the-dbt-project-on-its-own-sandbox)):

```powershell
dbt docs generate
dbt docs serve --port 8081
```

Open http://localhost:8081 (port 8081, because Airflow may be using 8080).
Press `Ctrl+C` in the terminal to stop the site.

- **Metrics** in the left menu lists all 23 metrics.
  Select one, such as **Average Order Value**, to see its description and the metrics it's built from.
- **Semantic Models** lists the six semantic models that connect metrics to tables.
- The **lineage graph** (the round button, bottom right, then the expand icon) shows the whole chain:

![dbt docs lineage: seeds and models on the left, semantic models in light pink, metrics in pink on the right](airflow-dbt-cosmos/docs/images/dbt-docs-lineage.png)

Read it left to right: raw seeds, staging and mart models (blue), the semantic models on top of them (light pink), then the metrics (pink).
Simple metrics such as **Net Revenue** come straight from a semantic model; composite ones such as **Average Order Value** and **Gross Margin** are built from other metrics.
If a number looks wrong, this graph tells you which table to check.

**Follow one metric.**
The full graph is busy, so narrow it to one metric.
In the graph's `--select` box, type `+average_order_value` and select **Update Graph**.
The `+` in front means "this node and everything upstream of it":

![dbt docs lineage for +average_order_value: raw_orders, stg_orders, fct_orders, the orders semantic model, Completed Orders and Net Revenue, then Average Order Value](airflow-dbt-cosmos/docs/images/dbt-docs-lineage-aov.png)

This is the whole story of one number, from left to right:

1. `raw_orders` is the CSV seed with every order.
2. `stg_orders` cleans types and text.
3. `fct_orders` applies the business rule: only completed orders count, so revenue and cost are zero for any other status.
4. `orders` is the semantic model on top of `fct_orders`.
   It declares the entities, dimensions and simple metrics.
5. **Completed Orders** counts completed orders, and **Net Revenue** sums their revenue after discounts.
6. **Average Order Value** is a ratio metric: Net Revenue divided by Completed Orders.

So if Average Order Value looks wrong, there are only these seven places to check.
And because it's a ratio of two sums, not an average of row values, it stays correct whether you group it by month, channel or country.

`dbt docs generate` prints a few warnings about the "OSI document" for cumulative and conversion metrics.
They are expected: dbt also exports the metrics in the Open Semantic Interchange format, which can't fully express those two types yet.

### Using a metric

Metrics are the last layer, and they stay thin: business logic lives in the mart models, and a metric only aggregates a column.
`net_revenue` is just `sum(recognized_net_amount)` on `fct_orders`.
In production, dbt recommends three things:

1. **Query metrics by name through the Semantic Layer.**
   BI tools, notebooks and apps connect to dbt's Semantic Layer, through its APIs (JDBC, GraphQL, Python SDK) or integrations such as Tableau, Power BI and Google Sheets.
   They ask for a metric with dimensions and filters, dbt writes the SQL, and every tool gets the same number.
   Locally, `mf query` does the same thing; use it to develop and test metrics.
2. **Publish saved queries as tables for tools that can't connect.**
   A saved query names a common set of metrics and a grain once, and an export writes it to the warehouse after each dbt job.
   This project defines one in [`_saved_queries.yml`](dbt-semantic-layer-demo/models/marts/_saved_queries.yml):

   ```yaml
   saved_queries:
     - name: customer_monthly_metrics
       query_params:
         metrics: [net_revenue, completed_orders, gross_profit]
         group_by:
           - "Entity('customer')"
           - "TimeDimension('metric_time', 'month')"
       exports:
         - name: customer_monthly_metrics
           config:
             export_as: table
             schema: metrics
   ```

   Exports run in dbt Cloud jobs.
   With dbt Core, you schedule the equivalent yourself, for example as an Airflow task that runs `mf query --saved-query customer_monthly_metrics` and loads the result.
3. **Declare who uses a metric as an exposure**, so dbt docs shows which dashboards are affected before anyone changes it:

   ```yaml
   exposures:
     - name: revenue_dashboard
       type: dashboard
       owner:
         name: Analytics team
       depends_on:
         - metric('net_revenue')
         - metric('average_order_value')
   ```

Avoid copying a metric's SQL into a downstream model, building models on top of metric results, and averaging a ratio column in a dashboard.
If another model needs the same logic, reuse the mart column (`recognized_net_amount`); if a dashboard needs a ratio, give it the parts (`net_revenue`, `completed_orders`) and let it divide.

**Next:** [Step 4, understand how it works](#the-learning-path).
