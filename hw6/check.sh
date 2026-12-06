#!/bin/bash
set -uo pipefail
source "$(dirname "$0")/common.sh"

RAW_ROWS=$(($(wc -l < "$SRC") - 1))
RAW_SIZE=$(sql -At -c "SELECT pg_size_pretty($(stat -c %s "$SRC")::bigint)")
echo "$SRC - $RAW_ROWS rows, $RAW_SIZE"

IFS='|' read -r SIZE DAILY_SIZE <<< "$(sql -At -c "SELECT
    pg_size_pretty(pg_total_relation_size('team04.team04_taxi')),
    pg_size_pretty(pg_total_relation_size('team04.team04_daily'))")"

ROWS=$(sql -At -c "SELECT count(*) FROM team04.team04_taxi")
echo "team04_taxi - ${ROWS:-0} rows, $SIZE"

IFS='|' read -r DAYS TRIPS <<< "$(sql -At -c "SELECT count(*), sum(trips) FROM team04.team04_daily")"
echo "team04_daily - ${DAYS:-0} days, ${TRIPS:-0} trips, $DAILY_SIZE"

IFS='|' read -r SEGS SKEW SEG_OK <<< "$(sql -At -c "SELECT
    string_agg(seg || ': ' || n, ', ' ORDER BY seg),
    round(max(n)::numeric / min(n), 2),
    count(*) = (SELECT count(*) FROM gp_segment_configuration WHERE content >= 0 AND role = 'p')
        AND max(n) <= 2 * min(n)
FROM (SELECT gp_segment_id AS seg, count(*) AS n FROM team04.team04_taxi GROUP BY 1) s")"
echo "segments - $SEGS, skew $SKEW"

MOTIONS=$(sql -At -c "EXPLAIN SELECT * FROM team04.team04_taxi t
    JOIN public.taxi_zones z ON z.location_id = t.pickup_zone_id" | grep -cE "Redistribute|Broadcast")
echo "join with taxi_zones - $MOTIONS redistribute/broadcast motions"

EXT=$(sql -At -c "SELECT to_regclass('team04.team04_ext') IS NULL")
[ "$EXT" = t ] && echo "team04_ext - dropped" || echo "team04_ext - exists"
[ -e "$CSV" ] && echo "$CSV - exists" || echo "$CSV - removed"

sql -f queries.sql
sql -c "SELECT * FROM team04.team04_daily ORDER BY day"

[ "${ROWS:-0}" = "$RAW_ROWS" ] && [ "${TRIPS:-0}" = "$RAW_ROWS" ] && [ "$SEG_OK" = t ] \
    && [ "$EXT" = t ] && [ ! -e "$CSV" ]
