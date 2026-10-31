#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/common.sh"

as_hadoop tee job.py < job.py > /dev/null
as_hadoop spark-submit job.py "hdfs://$NAMENODE:9000$DATA_DIR" "$TABLE"
