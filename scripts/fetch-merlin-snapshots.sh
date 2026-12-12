#!/bin/bash
# Merlin Linux – pobiera pakiet Kopie systemu (Merlin Snapshots) do $EXTRA_DEBS.
set -euo pipefail
PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
. "$PROJECT/config/build.conf"
exec "$PROJECT/scripts/fetch-merlin-deb.sh" "$SNAPSHOTS_REPO"
