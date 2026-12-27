#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -f "$tmp/smoke"; rmdir "$tmp"' EXIT
sources=()
for file in Sources/*.swift; do
    if [[ "$file" != Sources/App.swift ]]; then sources+=("$file"); fi
done
swiftc -parse-as-library "${sources[@]}" "${1:-Checks/Smoke.swift}" -o "$tmp/smoke"
"$tmp/smoke" "${2:-}"
