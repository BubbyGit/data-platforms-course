#!/bin/bash
set -uo pipefail
source "$(dirname "$0")/common.sh"

APP=$(as_hadoop yarn application -list -appStates ALL -appTypes SPARK 2> /dev/null \
    | grep ^application_ | sort -V | tail -1 | awk '{print $1, $2, $6, $7}')
echo "yarn - $APP"

RAW=$(as_hadoop hdfs dfs -cat "$DATA_DIR/*")
RAW_ROWS=$(wc -l <<< "$RAW")
RAW_BOROUGHS=$(cut -d, -f13 <<< "$RAW" | sort -u | wc -l)
echo "hdfs $DATA_DIR - $RAW_ROWS trips, $RAW_BOROUGHS boroughs"

read -r ROWS TRIPS <<< "$(hql -e "SELECT count(*), sum(trips) FROM $TABLE")"
PARTS=$(hql -e "SHOW PARTITIONS $TABLE" | wc -l)
echo "hive $TABLE - ${ROWS:-0} rows, ${TRIPS:-0} trips, $PARTS partitions"
hql -e "SELECT * FROM $TABLE LIMIT 3"

[[ "$APP" == *" taxi-hourly "*" SUCCEEDED" ]] && [ "${TRIPS:-0}" = "$RAW_ROWS" ] && [ "$PARTS" = "$RAW_BOROUGHS" ]
