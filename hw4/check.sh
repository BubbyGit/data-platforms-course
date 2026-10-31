#!/bin/bash
set -uo pipefail
source "$(dirname "$0")/common.sh"

APP=$(as_hadoop yarn application -list -appStates ALL -appTypes SPARK 2> /dev/null \
    | grep ^application_ | sort -V | tail -1 | awk '{print $1, $2, $6, $7}')
echo "yarn - $APP"

RAW=$(as_hadoop hdfs dfs -cat "$DATA_DIR/*")
RAW_ROWS=$(wc -l <<< "$RAW")
RAW_DAYS=$(cut -c1-10 <<< "$RAW" | sort -u | wc -l)
echo "hdfs $DATA_DIR - $RAW_ROWS trips, $RAW_DAYS days"

read -r ROWS TRIPS DAYS <<< "$(hql -e "SELECT count(*), sum(trips), count(DISTINCT pickup_date) FROM $TABLE")"
PARTS=$(hql -e "SHOW PARTITIONS $TABLE" | wc -l)
echo "hive $TABLE - ${ROWS:-0} rows, ${TRIPS:-0} trips, ${DAYS:-0} days, $PARTS partitions"
hql -e "SELECT * FROM $TABLE LIMIT 3"

[[ "$APP" == *" SUCCEEDED" ]] && [ "${TRIPS:-0}" = "$RAW_ROWS" ] \
    && [ "${DAYS:-0}" = "$RAW_DAYS" ] && [ "$PARTS" = "$RAW_DAYS" ]
