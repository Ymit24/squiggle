#!/usr/bin/env bash
# Downloads the Drift web worker and sqlite3 WebAssembly module matching the
# drift and sqlite3 versions locked in pubspec.lock. Run after upgrading either.
set -euo pipefail
cd "$(dirname "$0")/.."

locked_version() {
  awk -v pkg="  $1:" '$0 == pkg { found = 1 } found && /version:/ { gsub(/"/, "", $2); print $2; exit }' pubspec.lock
}

drift="$(locked_version drift)"
sqlite3="$(locked_version sqlite3)"
releases=https://github.com/simolus3

curl -fsSL -o web/drift_worker.js "$releases/drift/releases/download/drift-$drift/drift_worker.js"
curl -fsSL -o web/sqlite3.wasm "$releases/sqlite3.dart/releases/download/sqlite3-$sqlite3/sqlite3.wasm"
echo "Updated web assets: drift $drift, sqlite3 $sqlite3"
