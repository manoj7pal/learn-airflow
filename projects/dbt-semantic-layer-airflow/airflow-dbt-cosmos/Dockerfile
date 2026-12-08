FROM astrocrpublic.azurecr.io/runtime:3.3-12

# dbt gets its own virtualenv so its dependencies never clash with Airflow's.
RUN uv venv --quiet --python 3.12 /usr/local/airflow/dbt_venv \
 && uv pip install --quiet --python /usr/local/airflow/dbt_venv/bin/python -r dbt-requirements.txt

# Stop Cosmos from hashing the dbt project's local .venv (slow DAG parsing).
ENV AIRFLOW__COSMOS__PROJECT_HASH_EXCLUDED_DIRS=".venv,venv,__pycache__"

RUN mkdir -p /usr/local/airflow/warehouse

# `mf` in `astro dev bash` queries metrics from the warehouse the DAG builds.
RUN chmod +x /usr/local/airflow/bin/mf
ENV PATH="/usr/local/airflow/bin:${PATH}"
