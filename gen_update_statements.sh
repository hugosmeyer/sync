#!/usr/bin/env bash
# Generate update <tablename> set <lastcol> = <lastcol>; for every table in static.ini [Tables].
# Uses Java + Informix (same config as Sync) to get the last column per table from syscolumns.
#
# Usage:
#   ./gen_update_statements.sh [--config path] [--database path]

set -e
ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT"
mvn -q compile
CP="target/classes:$(mvn -q dependency:build-classpath -Dmdep.outputFile=/dev/stdout)"
exec java -cp "$CP" sync.GenUpdateStatements "$@"
