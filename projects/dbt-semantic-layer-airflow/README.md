# dbt Semantic Layer + Airflow

A dbt Semantic Layer, orchestrated by Apache Airflow with Astronomer Cosmos.
It runs on a laptop with DuckDB, and every piece is open source.

| Folder | What it is | Start here |
|--------|------------|------------|
| [`dbt-semantic-layer-demo/`](dbt-semantic-layer-demo) | dbt project: seeds, staging and mart models, plus semantic models and metrics (MetricFlow) | [README](dbt-semantic-layer-demo/README.md) |
| [`airflow-dbt-cosmos/`](airflow-dbt-cosmos) | Astro CLI project: Airflow 3.3 runs the dbt project, one task per model | [README](airflow-dbt-cosmos/README.md) |

![Local architecture](airflow-dbt-cosmos/docs/diagrams/local-architecture.excalidraw.svg)

The two folders must stay side by side. Airflow mounts `../dbt-semantic-layer-demo`
read-only, so there is one copy of the dbt project and the two never drift.

## Quick start

```powershell
git clone https://github.com/manoj7pal/learn-airflow.git
cd learn-airflow/projects/dbt-semantic-layer-airflow
```

1. **Explore the semantic layer.** Follow
   [dbt-semantic-layer-demo/README.md](dbt-semantic-layer-demo/README.md) to
   build the models and query metrics such as `net_revenue` with `mf query`.
2. **Orchestrate it.** Follow
   [airflow-dbt-cosmos/README.md](airflow-dbt-cosmos/README.md) to start
   Airflow with `astro dev start` and run the DAG at http://localhost:8080.

## Learn more

- [SEMANTIC_LAYER_GUIDE.md](dbt-semantic-layer-demo/SEMANTIC_LAYER_GUIDE.md):
  entities, dimensions and all five metric types
- [airflow-dbt-cosmos/docs/README.md](airflow-dbt-cosmos/docs/README.md): how
  Cosmos works, with hands-on exercises
