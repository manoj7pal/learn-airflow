# dbt Semantic Layer + Airflow

A dbt Semantic Layer, orchestrated by Apache Airflow with Astronomer Cosmos.
It runs on a laptop with DuckDB, and every piece is open source.

| Folder | What it is | Start here |
|--------|------------|------------|
| [`dbt-semantic-layer-demo/`](dbt-semantic-layer-demo) | dbt project: seeds, staging and mart models, plus semantic models and metrics (MetricFlow) | [README](dbt-semantic-layer-demo/README.md) |
| [`airflow-dbt-cosmos/`](airflow-dbt-cosmos) | Astro CLI project: Airflow 3.3 runs the dbt project, one task per model | [README](airflow-dbt-cosmos/README.md) |

![Local architecture](airflow-dbt-cosmos/docs/diagrams/local-architecture.excalidraw.svg)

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
Docker Desktop must be running before you start Airflow.

## Quick start

```powershell
git clone https://github.com/manoj7pal/learn-airflow.git
cd learn-airflow/projects/dbt-semantic-layer-airflow
```

1. **Explore the semantic layer.** Follow [Run it without Docker](#run-it-without-docker-sandbox) to build the models and query metrics such as `net_revenue` with `mf query`.
   This is a local sandbox with its own DuckDB file; no Docker needed.
2. **Orchestrate it.** Follow [airflow-dbt-cosmos/README.md](airflow-dbt-cosmos/README.md) to start Airflow with `astro dev start`, run the DAG at http://localhost:8080, then query the metrics it built with `mf` inside `astro dev bash`.

In the Airflow setup there is one warehouse: the DAG writes to it and `mf` reads from it, so the metrics always match the last successful run.

## Run it without Docker (sandbox)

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
- **Separate database.** The sandbox writes to `dbt-semantic-layer-demo/semantic_layer_demo.duckdb`, not to the Airflow warehouse, so it won't show what an Airflow run built.
- **PowerShell blocks `Activate.ps1`?** See the fix in the [dbt project README](dbt-semantic-layer-demo/README.md#quick-start-powershell).

## Learn more

- [SEMANTIC_LAYER_GUIDE.md](dbt-semantic-layer-demo/SEMANTIC_LAYER_GUIDE.md): entities, dimensions and all five metric types
- [airflow-dbt-cosmos/docs/README.md](airflow-dbt-cosmos/docs/README.md): how Cosmos works, with hands-on exercises
