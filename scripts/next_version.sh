#!/usr/bin/env bash
# Prints the version the next release will publish.
set -euo pipefail
cd "$(dirname "$0")/.."
current=$(sed -n 's/^version: \([0-9.]*\).*/\1/p' pubspec.yaml)
IFS=. read -r major minor patch <<<"$current"
echo "$major.$minor.$((patch + 1))"
