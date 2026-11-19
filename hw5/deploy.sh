#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/common.sh"

[ -x "$SPARK_HOME/bin/spark-submit" ] || { echo "no spark - run ../hw4/deploy.sh" >&2; exit 1; }
systemctl is-active -q hive@metastore || { echo "no hive - run ../hw3/deploy.sh" >&2; exit 1; }
as_hadoop hdfs dfs -test -d "$DATA_DIR" || { echo "no $DATA_DIR - run ../hw3/load.sh" >&2; exit 1; }

sudo apt-get update -qq
sudo apt-get install -y -qq python3-venv > /dev/null

sudo python3 -m venv "$VENV"
sudo "$VENV/bin/pip" install -q "prefect==$PREFECT_VERSION" "onetl==$ONETL_VERSION"
SITE=$("$VENV/bin/python" -c 'import site; print(site.getsitepackages()[0])')
printf '%s\n' "$SPARK_HOME/python" "$SPARK_HOME"/python/lib/py4j-*-src.zip | sudo tee "$SITE/spark.pth" > /dev/null
sudo chown -R "$HADOOP_USER:$HADOOP_USER" "$VENV"

./run.sh
./check.sh
