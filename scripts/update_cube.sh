#!/bin/sh
# Re-download the cube list from CubeCobra into data/cube.csv.
set -e
cd "$(dirname "$0")/.."
curl -sSLf "https://cubecobra.com/cube/download/csv/52ac6f0d-a1e0-4610-b9cf-612868b27e72" -o data/cube.csv
echo "data/cube.csv: $(($(wc -l < data/cube.csv) - 1)) cards"
