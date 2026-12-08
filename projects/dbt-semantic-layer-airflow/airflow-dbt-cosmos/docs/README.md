# Learning guide: Airflow + dbt with Cosmos

Step 4 of the [learning path](../../README.md#the-learning-path).
It assumes you have [run the DAG](../README.md#run-the-dag) once, so you can look at the Airflow UI while you read.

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
| `dbt-requirements.txt` | Python packages for the dbt venv: dbt-core, the DuckDB adapter and MetricFlow. |
| `dbt/profiles/profiles.yml` | How dbt connects to DuckDB *inside the container*. |
| `docker-compose.override.yml` | **Links** your real dbt project into Airflow (no copy) and puts the warehouse on a shared volume. |
| `bin/mf` | Runs MetricFlow against the warehouse the DAG builds. |
| `.astro/config.yaml` | Astro CLI settings (Postgres on port 5436). |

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

### Where does the data go?
The same file mounts a Docker volume named `warehouse` into every Airflow container.
The DAG writes the DuckDB file there, and `mf` in `astro dev bash` reads the same file.
That's why the metrics you query always match the last successful run, and why the data survives `astro dev stop`.

## 3. The four Cosmos config objects

| Object | Question it answers | In this project |
|--------|--------------------|-----------------|
| `ProjectConfig` | Where is the dbt project? | `/usr/local/airflow/dbt/dbt_semantic_layer_demo` |
| `ProfileConfig` | How does dbt connect to the database? | `profiles.yml`, profile `dbt_semantic_layer_demo`, target `dev` |
| `ExecutionConfig` | Which dbt runs the tasks? | `dbt_venv/bin/dbt` |
| `RenderConfig` | How is the task graph built? | Cosmos runs `dbt ls` to list models and their dependencies |

`DbtDag` takes these four plus normal Airflow DAG settings (`schedule`, `start_date`, `catchup`, ...).
There is also `DbtTaskGroup`, which lets you put dbt *inside* a bigger DAG (e.g. `extract >> dbt >> notify`).

## 4. Reading the DAG

Open the [Graph view of your run](../README.md#run-the-dag).
Nobody wrote those tasks by hand: Cosmos generated them from the dbt project.

- The 3 seeds are on the left.
- Each model is a task group in `ref()` order: `stg_orders` feeds `fct_orders`, which feeds `fct_completed_orders`.
- Every group holds a `run` task, then a `test` task.
  If the test fails, nothing downstream runs.
- Task ids look like `raw_orders_seed`, `stg_orders.run`, `stg_orders.test`.

`max_active_tasks=1` makes tasks run one at a time because DuckDB is a single file that only one process can write at once.
On Snowflake/Postgres/BigQuery you'd remove it and let models run in parallel.

## 5. Try these (best way to learn)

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

## 6. Changing the setup

| You want to | Do this |
|-------------|---------|
| Add a Python package to Airflow | Add it to `requirements.txt`, then `astro dev restart`. |
| Change the dbt version | Edit `dbt-requirements.txt`, then `astro dev restart`. |
| Use a real warehouse | Replace the DuckDB profile and adapter, and remove `max_active_tasks=1`. |

## Learn more

- [Learning the dbt Semantic Layer](../../dbt-semantic-layer-demo/SEMANTIC_LAYER_GUIDE.md): the other half of this project.
- [Cosmos documentation](https://astronomer.github.io/astronomer-cosmos/)
- [dbt Semantic Layer documentation](https://docs.getdbt.com/docs/use-dbt-semantic-layer/dbt-sl)
