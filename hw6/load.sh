#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/common.sh"

WHO=$(sql -At -c "SELECT current_user || '@' || current_database()")
echo "psql - $WHO"
[ "$WHO" = "$TEAM@$DB" ]

cp "$SRC" "$CSV"
ROWS=$(($(wc -l < "$CSV") - 1))
echo "$CSV - $ROWS rows"

EXT_ROWS=$(sql -At -v url="$URL" -f ext.sql)
echo "team04_ext - $EXT_ROWS rows"
[ "$EXT_ROWS" = "$ROWS" ]

sql -f load.sql
rm "$CSV"

./check.sh
