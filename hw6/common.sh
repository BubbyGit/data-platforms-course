cd "$(dirname "${BASH_SOURCE[0]}")"
source ./cluster.conf

command -v psql > /dev/null || source /usr/cloudberry-db/cloudberry-env.sh

SRC="$GPFDIST_DIR/$SRC_FILE"
CSV="$GPFDIST_DIR/$TEAM/$SRC_FILE"
URL="gpfdist://$GPFDIST_HOST:$GPFDIST_PORT/$TEAM/$SRC_FILE"

sql() {
    PGOPTIONS="-c client_min_messages=warning" \
        psql -X -q -v ON_ERROR_STOP=1 -h "$COORDINATOR" -U "$TEAM" -d "$DB" "$@"
}
