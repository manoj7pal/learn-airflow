# Learning guide: Airflow + dbt with Cosmos

## 1. The idea in one paragraph

**dbt** knows *how* to transform data (models, tests).
**Airflow** knows *when* to run things, and shows you what ran, what failed, and lets you retry.
**Cosmos** is the bridge: it reads your dbt project and creates **one Airflow task per dbt model** (plus a test task after each), wired in the same order as your `ref()`s.
So instead of one big "dbt build" box, you see every model in the Airflow UI and can retry just the one that failed.

![How Cosmos turns a dbt model into Airflow tasks](diagrams/cosmos-translation.excalidraw.svg)

## 2. The files (there are only a few)

| File | What it does |
|------|--------------|
| `dags/dbt_semantic_layer_demo.py` | **The DAG.** Four Cosmos config objects + one `DbtDag`. Read this first. |
| `Dockerfile` | Builds the Airflow image and installs dbt in its own virtual env (`dbt_venv`). |
| `requirements.txt` | Python packages for Airflow itself: just Cosmos. |
| `dbt-requirements.txt` | Python packages for the dbt venv: dbt-core + DuckDB adapter. |
| `dbt/profiles/profiles.yml` | How dbt connects to DuckDB *inside the container*. |
| `docker-compose.override.yml` | **Links** your real dbt project into Airflow (no copy). |

### Why is dbt in a separate virtual env?
Airflow and dbt each depend on many libraries with pinned versions.
In one environment they eventually conflict.
Separate venv = no conflicts.
That's why the DAG points Cosmos at `/usr/local/airflow/dbt_venv/bin/dbt`.

### How is the dbt project "linked"?
`docker-compose.override.yml` mounts `../dbt-semantic-layer-demo` into the containers at `/usr/local/airflow/dbt/dbt_semantic_layer_demo` (read-only).
There is one copy of the dbt project, the original.
Edit a model there and Airflow picks it up on the next DAG refresh (about 30 s).
No restart needed.

## 3. The four Cosmos config objects

| Object | Question it answers | In this project |
|--------|--------------------|-----------------|
| `ProjectConfig` | Where is the dbt project? | `/usr/local/airflow/dbt/dbt_semantic_layer_demo` |
| `ProfileConfig` | How does dbt connect to the database? | `profiles.yml`, profile `dbt_semantic_layer_demo`, target `dev` |
| `ExecutionConfig` | Which dbt runs the tasks? | `dbt_venv/bin/dbt` |
| `RenderConfig` | How is the task graph built? | Cosmos runs `dbt ls` to list models and their dependencies |

`DbtDag` takes these four plus normal Airflow DAG settings (`schedule`, `start_date`, `catchup`, ...).
There is also `DbtTaskGroup`, which lets you put dbt *inside* a bigger DAG (e.g. `extract >> dbt >> notify`).

## 4. What the DAG looks like

![DAG task graph](diagrams/dag-flow.excalidraw.svg)

Task ids look like `raw_orders_seed`, `stg_orders.run`, `stg_orders.test`.
Click any task, then **Logs**: you'll see the exact `dbt run --select ...` command Cosmos ran and dbt's normal output.

`max_active_tasks=1` makes tasks run one at a time because DuckDB is a single file that only one process can write at once.
On Snowflake/Postgres/BigQuery you'd remove it and let models run in parallel.

## 5. Run it

```powershell
cd projects/dbt-semantic-layer-airflow/airflow-dbt-cosmos
astro dev start
```

1. Open http://localhost:8080
2. Click **dbt_semantic_layer_demo**, then **Graph** to see the tasks.
3. Click **Trigger** (▶) and watch the boxes turn green.
4. Click a task, then **Logs** to see the dbt command and output.

Other useful commands:

```powershell
astro dev restart   # after changing Dockerfile / requirements
astro dev stop      # stop (keeps the warehouse)
astro dev kill      # stop and delete everything, including the warehouse
astro dev bash      # shell inside the Airflow container
```

Query the metrics the DAG built (inside `astro dev bash`):

```bash
mf query --metrics net_revenue,average_order_value --group-by order__sales_channel
```

This is the whole point of the project: Airflow keeps the tables fresh, and the semantic layer turns them into metrics.
Both use the same warehouse, a DuckDB file on a shared Docker volume.

## 6. Try these (best way to learn)

1. **Break a model.** In `../dbt-semantic-layer-demo/models/staging/stg_orders.sql` select a column that doesn't exist.
   Trigger the DAG.
   Which task fails?
   Which tasks never run?
   Do the `events` models still succeed?
   Fix it, then click the failed task, **Clear**, and watch only that part rerun.
2. **Make a test fail.** Change one `order_status` in `seeds/raw_orders.csv` to `shipped`.
   Which task fails: the seed, the run, or the test?
3. **Add a model.** Create `models/marts/fct_daily_revenue.sql` that selects from `fct_orders`.
   Wait ~30 s, refresh the Graph view, and the new task appears.
4. **Run only part of the project.** In the DAG add `select=["path:models/staging"]` to `RenderConfig`.
   What disappears?
5. **Schedule it.** Change `schedule=None` to `"@daily"`.
6. **Use a task group.** Rewrite the DAG with `DbtTaskGroup` inside a normal `with DAG(...)` block, with an `EmptyOperator` before and after it.

## 7. Troubleshooting

| Problem | Fix |
|---------|-----|
| DAG doesn't appear / "Broken DAG" banner | `astro dev run dags list-import-errors` shows the Python error. |
| `Could not find the dbt project` | The mount is missing: check `docker-compose.override.yml`, then `astro dev restart`. |
| `Could not set lock on file ... .duckdb` | Something else is using the warehouse. Wait for the DAG run to finish before running `mf`, and keep `max_active_tasks=1`. |
| Port 8080 / 5436 already in use | Stop the other Airflow project (`astro dev stop` in `learning-airflow`). |
