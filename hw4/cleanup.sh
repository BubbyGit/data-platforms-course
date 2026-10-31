#!/bin/bash
set -uo pipefail
source "$(dirname "$0")/common.sh"

read -r -p "rm $SPARK_HOME $SPARK_JARS, drop $TABLE [y/N] " answer
[ "$answer" = "y" ] || exit 0

hql -e "DROP TABLE IF EXISTS $TABLE"
as_hadoop hdfs dfs -rm -r -f -skipTrash "$SPARK_JARS"
as_hadoop rm -f job.py
sudo rm -rf "$SPARK_HOME" /etc/profile.d/spark.sh
