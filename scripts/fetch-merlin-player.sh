#!/bin/bash
# Merlin Linux – pobiera pakiet Merlin Player do $EXTRA_DEBS.
set -euo pipefail
PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
. "$PROJECT/config/build.conf"
exec "$PROJECT/scripts/fetch-merlin-deb.sh" "$PLAYER_REPO"
