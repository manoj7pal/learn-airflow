# dbt Semantic Layer demo

A small e-commerce dbt project for learning the dbt Semantic Layer, from basic concepts to advanced MetricFlow metrics.
It uses CSV seeds and DuckDB, so no cloud warehouse is required.

- **Run it:** follow [Step 1 of the learning path](../README.md#step-1-run-the-dbt-project-on-its-own-sandbox).
- **Learn it:** read [SEMANTIC_LAYER_GUIDE.md](SEMANTIC_LAYER_GUIDE.md).

The YAML uses the dbt v1.12+ semantic specification.
`mf` is the command for local, self-hosted MetricFlow; in dbt Platform the equivalent commands use `dbt sl`.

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
profiles.yml            DuckDB connection for the sandbox
SEMANTIC_LAYER_GUIDE.md Lesson and interview questions
```
