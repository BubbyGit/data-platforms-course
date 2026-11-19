#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/common.sh"

as_hadoop tee flow.py < flow.py > /dev/null
as_hadoop env PREFECT_SERVER_ANALYTICS_ENABLED=false "$VENV/bin/python" flow.py "$NAMENODE" "$DATA_DIR" "$TABLE"
