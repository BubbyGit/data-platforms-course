#!/bin/bash
set -uo pipefail
source "$(dirname "$0")/common.sh"

read -r -p "rm $VENV, drop $TABLE [y/N] " answer
[ "$answer" = "y" ] || exit 0

hql -e "DROP TABLE IF EXISTS $TABLE"
as_hadoop rm -rf flow.py .prefect
sudo rm -rf "$VENV"
