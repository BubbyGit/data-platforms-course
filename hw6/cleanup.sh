#!/bin/bash
set -uo pipefail
source "$(dirname "$0")/common.sh"

read -r -p "drop team04_taxi team04_daily team04_ext, rm $CSV [y/N] " answer
[ "$answer" = "y" ] || exit 0

sql -c "DROP EXTERNAL TABLE IF EXISTS team04.team04_ext" \
    -c "DROP TABLE IF EXISTS team04.team04_daily, team04.team04_taxi"
rm -f "$CSV"
