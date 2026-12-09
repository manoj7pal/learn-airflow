# airflow-dbt-cosmos

Step 2 of the [learning path](../README.md#the-learning-path): run the dbt project on a schedule with Apache Airflow.

[Astronomer Cosmos](https://github.com/astronomer/astronomer-cosmos) turns every dbt seed and model into its own Airflow task, followed by a test task.
You can see each model in the Airflow UI and retry only the one that failed.

![Local architecture](docs/diagrams/local-architecture.excalidraw.svg)

| Piece | Version | Role |
|-------|---------|------|
| Astro Runtime | 3.3 (Airflow 3.3, Python 3.14) | Runs Airflow in Docker |
| Astronomer Cosmos | 1.16 | Turns the dbt project into Airflow tasks |
| dbt Core + dbt-duckdb | 1.12 / 1.11 | Runs the models, in its own Python 3.12 virtualenv |
| MetricFlow | 0.16 (`mf`) | Queries metrics by name from the warehouse the DAG builds |
| DuckDB | 2.0 | The warehouse: one file on a shared Docker volume |

The dbt project is **linked, not copied**: Airflow reads `../dbt-semantic-layer-demo` directly, so a model you edit there shows up in Airflow about 30 seconds later.
There is **one warehouse**: the DAG writes to it and `mf` reads from it, so the metrics you query are exactly what the last run built.

## Start Airflow

You need the [prerequisites](../README.md#prerequisites), with Docker Desktop running.
From the project folder (`learn-airflow/projects/dbt-semantic-layer-airflow`):

```powershell
cd airflow-dbt-cosmos
astro dev start
```

The first start builds the image, which takes a few minutes.
It's ready when the output ends with:

```text
➤ Airflow UI: http://localhost:8080
➤ Postgres Database: postgresql://localhost:5436/postgres
➤ The default Postgres DB credentials are: postgres:postgres
```

## Run the DAG

1. Open http://localhost:8080.
   No login is needed locally.
2. Select the **dbt_semantic_layer_demo** DAG and open the **Graph** tab.
   You should see **23 tasks**: 3 seeds (`raw_customers_seed`, ...) and a `.run` and `.test` task for each of the 10 models (`stg_orders.run`, `stg_orders.test`, ...).
3. Select **Trigger**.
   Each seed, model and test turns green in dependency order.
   A full run takes about 1 to 2 minutes (longer the first time) because tasks run one at a time.
   When it's done, the **Overview** tab shows **Failed Tasks: 0** and **Failed Runs: 0**.
4. Select any task, then **Logs**, to see the `dbt run --select <model>` command Cosmos ran and dbt's output.
   A successful task log ends with lines like:

   ```text
   OK created sql view model analytics.stg_orders ......... [OK in 0.05s]
   Completed successfully
   Done. PASS=1 WARN=0 ERROR=0 SKIP=0 NO-OP=0 REUSED=0 TOTAL=1
   ```

A finished run looks like this in the **Graph** view:

![A successful run in the Airflow Graph view](docs/images/dag-run-graph.png)

Each green box is one dbt model's task group, wired in `ref()` order.
`stg_orders` is expanded to show what's inside every group: a `run` task, then a `test` task.
Select **+ 2 Tasks** on any group to expand it.

You can also check the run from the terminal:

```powershell
astro dev run dags list-runs dbt_semantic_layer_demo
```

The `state` column shows `success` for a finished run, `running` while it's in progress, and `failed` if a task failed.

## Query the metrics the DAG built

Open a shell in the Airflow container and ask MetricFlow for metrics by name:

```powershell
astro dev bash
```

```bash
mf list metrics
mf query --metrics net_revenue,average_order_value --group-by order__sales_channel
mf query --metrics net_revenue --group-by metric_time__month
```

The first query returns the same table as the sandbox, now built by Airflow:

```text
order__sales_channel      net_revenue    average_order_value
----------------------  -------------  ---------------------
web                               985                140.714
mobile                            860                172
```

`mf` here is a small wrapper (`bin/mf`) that parses the current dbt project and queries the warehouse the DAG writes to.
Type `exit` to leave the shell.

## Everyday commands

```powershell
astro dev start                      # start Airflow
astro dev stop                       # stop it; the warehouse is kept
astro dev restart                    # rebuild after changing Dockerfile or requirements
astro dev kill                       # stop and delete everything, including the warehouse
astro dev bash                       # open a shell in the Airflow container
astro dev run dags list-import-errors   # show why a DAG failed to load
```

## Troubleshooting

| Problem | Fix |
|---------|-----|
| `astro` is not recognized | Open a new terminal after installing the Astro CLI. |
| DAG missing or "Broken DAG" banner | Run `astro dev run dags list-import-errors`. |
| `Could not find the dbt project` | Check that `../dbt-semantic-layer-demo` exists, then `astro dev restart`. |
| `Could not set lock on file ... .duckdb` | Something else is using the warehouse. Wait for the DAG run to finish before running `mf`, and keep `max_active_tasks=1`. |
| `mf`: `schema "analytics" does not exist` | The DAG hasn't run yet. Trigger it and wait for it to succeed. |
| Port 8080 or 5436 already in use | Stop the other Airflow project with `astro dev stop` in its folder. |

**Next:** [Step 3, see the end goal: a metric catalog](../README.md#step-3-see-the-end-goal-a-metric-catalog).
