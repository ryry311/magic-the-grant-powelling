#!/bin/sh
# Re-download the cube list from CubeCobra into collection/data/cube.csv.
# Overwrites any edits made in the binder's cube editor that aren't also on CubeCobra.
set -e
cd "$(dirname "$0")/.."
curl -sSLf "https://cubecobra.com/cube/download/csv/52ac6f0d-a1e0-4610-b9cf-612868b27e72" -o collection/data/cube.csv
echo "collection/data/cube.csv: $(($(wc -l < collection/data/cube.csv) - 1)) cards"
