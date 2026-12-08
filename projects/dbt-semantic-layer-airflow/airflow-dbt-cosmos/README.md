# airflow-dbt-cosmos

A small local Airflow project that runs the [`dbt-semantic-layer-demo`](../dbt-semantic-layer-demo) dbt project with [Astronomer Cosmos](https://github.com/astronomer/astronomer-cosmos).
Cosmos turns every dbt seed and model into its own Airflow task, followed by a test task.
You can see each model in the Airflow UI and retry only the one that failed.

![Local architecture](docs/diagrams/local-architecture.excalidraw.svg)

Everything is open source: Apache Airflow, Cosmos, dbt Core and MetricFlow (Apache 2.0), and DuckDB (MIT).
No cloud account is needed.

## What's in the box

| Piece | Version | Role |
|-------|---------|------|
| Astro Runtime | 3.3 (Airflow 3.3, Python 3.14) | Runs Airflow in Docker |
| Astronomer Cosmos | 1.16 | Turns the dbt project into Airflow tasks |
| dbt Core + dbt-duckdb | 1.12 / 1.11 | Runs the models, in its own Python 3.12 virtualenv |
| MetricFlow | 0.16 (`mf`) | Queries metrics by name from the warehouse the DAG builds |
| DuckDB | 2.0 | The warehouse: one file on a shared Docker volume |

The dbt project is **linked, not copied**.
`docker-compose.override.yml` mounts `../dbt-semantic-layer-demo` read-only into the Airflow containers.
Edit a model there, and Airflow picks it up on the next DAG parse, about 30 seconds later.

There is **one warehouse**.
Every Airflow container and `mf` use the same DuckDB file on the `warehouse` Docker volume, so the metrics you query are exactly what the last DAG run built.

## Prerequisites

- [Docker Desktop](https://www.docker.com/products/docker-desktop/), running
- [Astro CLI](https://www.astronomer.io/docs/astro/cli/install-cli)

  ```powershell
  winget install -e --id Astronomer.Astro
  ```

  On macOS: `brew install astro`.
  Open a new terminal after installing, so `astro` is on your PATH.
- About 4 GB of free RAM for Docker.
  Ports 8080 and 5436 must be free.

## Quick start

```powershell
git clone https://github.com/manoj7pal/learn-airflow.git
cd learn-airflow/projects/dbt-semantic-layer-airflow/airflow-dbt-cosmos
astro dev start
```

The first start builds the image, which takes a few minutes.
Then:

1. Open http://localhost:8080.
2. Select the **dbt_semantic_layer_demo** DAG and open the **Graph** tab.
3. Select **Trigger**.
   Each seed, model and test turns green in dependency order.
   A full run takes a few minutes because tasks run one at a time.
4. Select any task, then **Logs**, to see the `dbt run --select <model>` command Cosmos ran and dbt's output.

![The generated DAG](docs/diagrams/dag-flow.excalidraw.svg)

## Everyday commands

```powershell
astro dev start                      # start Airflow
astro dev stop                       # stop it; the warehouse is kept
astro dev restart                    # rebuild after changing Dockerfile or requirements
astro dev kill                       # stop and delete everything, including the warehouse
astro dev bash                       # open a shell in the Airflow container
astro dev run dags list-import-errors   # show why a DAG failed to load
```

## Query the metrics the DAG built

After a DAG run succeeds, open a shell in the Airflow container and ask MetricFlow for metrics by name:

```powershell
astro dev bash
```

```bash
mf list metrics
mf query --metrics net_revenue,average_order_value --group-by order__sales_channel
mf query --metrics net_revenue --group-by metric_time__month
```

You should see a table such as:

```text
order__sales_channel      net_revenue    average_order_value
----------------------  -------------  ---------------------
web                               985                140.714
mobile                            860                172
```

`mf` here is a small wrapper (`bin/mf`).
It parses the current dbt project and queries the same warehouse the DAG writes to.
Type `exit` to leave the shell.

The dbt project can also run on its own, without Docker, as a quick sandbox.
That sandbox keeps a **separate** DuckDB file, so it won't show what Airflow built.
See its [README](../dbt-semantic-layer-demo/README.md).

## Project layout

```text
dags/dbt_semantic_layer_demo.py   The DAG: four Cosmos configs and one DbtDag
Dockerfile                        Astro Runtime image + dbt in its own virtualenv
requirements.txt                  Packages for Airflow itself (Cosmos)
dbt-requirements.txt              Packages for the dbt virtualenv (dbt + MetricFlow)
bin/mf                            Runs MetricFlow against the DAG's warehouse
dbt/profiles/profiles.yml         How dbt connects to DuckDB inside the container
docker-compose.override.yml       Mounts the dbt project and the shared warehouse volume
.astro/config.yaml                Astro CLI settings (Postgres on port 5436)
docs/                             Learning guide, exercises and diagrams
```

## Making changes

| You want to | Do this |
|-------------|---------|
| Add or change a dbt model | Edit it in `../dbt-semantic-layer-demo`. Refresh the Graph view after about 30 seconds. |
| Run on a schedule | Change `schedule=None` to `"@daily"` in the DAG file. |
| Run only part of the project | Add `select=["path:models/staging"]` to `RenderConfig`. |
| Add a Python package to Airflow | Add it to `requirements.txt`, then `astro dev restart`. |
| Change the dbt version | Edit `dbt-requirements.txt`, then `astro dev restart`. |
| Use a real warehouse | Replace the DuckDB profile and adapter, and remove `max_active_tasks=1`. |

## Troubleshooting

| Problem | Fix |
|---------|-----|
| `astro` is not recognized | Open a new terminal after installing the Astro CLI. |
| DAG missing or "Broken DAG" banner | Run `astro dev run dags list-import-errors`. |
| `Could not find the dbt project` | Check that `../dbt-semantic-layer-demo` exists, then `astro dev restart`. |
| `Could not set lock on file ... .duckdb` | Something else is using the warehouse. Wait for the DAG run to finish before running `mf`, and keep `max_active_tasks=1`. |
| `mf`: `schema "analytics" does not exist` | The DAG hasn't run yet. Trigger it and wait for it to succeed. |
| Port 8080 or 5436 already in use | Stop the other Airflow project with `astro dev stop` in its folder. |

## Learn more

- [docs/README.md](docs/README.md): the learning guide.
  It explains each Cosmos config object and has six hands-on exercises.
- [Cosmos documentation](https://astronomer.github.io/astronomer-cosmos/)
- [dbt Semantic Layer documentation](https://docs.getdbt.com/docs/use-dbt-semantic-layer/dbt-sl)
