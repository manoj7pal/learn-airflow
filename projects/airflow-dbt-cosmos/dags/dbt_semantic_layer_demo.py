"""
### dbt Semantic Layer demo, run by Cosmos

Cosmos reads the dbt project and creates one Airflow task per dbt seed and
model, plus a test task after each model. Trigger it manually from the UI.
"""

from datetime import datetime

from cosmos import DbtDag, ExecutionConfig, ProfileConfig, ProjectConfig, RenderConfig
from cosmos.constants import InvocationMode

# Container paths: the project is mounted by docker-compose.override.yml,
# dbt is installed by the Dockerfile.
DBT_PROJECT_PATH = "/usr/local/airflow/dbt/dbt_semantic_layer_demo"
DBT_EXECUTABLE = "/usr/local/airflow/dbt_venv/bin/dbt"

project_config = ProjectConfig(DBT_PROJECT_PATH)

profile_config = ProfileConfig(
    profile_name="dbt_semantic_layer_demo",
    target_name="dev",
    profiles_yml_filepath="/usr/local/airflow/dbt/profiles/profiles.yml",
)

execution_config = ExecutionConfig(dbt_executable_path=DBT_EXECUTABLE)

# Builds the task graph with `dbt ls`. SUBPROCESS because dbt is not
# installed in Airflow's own Python environment.
render_config = RenderConfig(
    dbt_executable_path=DBT_EXECUTABLE,
    invocation_mode=InvocationMode.SUBPROCESS,
)

dbt_semantic_layer_demo = DbtDag(
    dag_id="dbt_semantic_layer_demo",
    project_config=project_config,
    profile_config=profile_config,
    execution_config=execution_config,
    render_config=render_config,
    schedule=None,
    start_date=datetime(2026, 1, 1),
    catchup=False,
    max_active_tasks=1,  # DuckDB allows only one writer at a time
    default_args={"retries": 1},
    tags=["dbt", "cosmos"],
    doc_md=__doc__,
)
