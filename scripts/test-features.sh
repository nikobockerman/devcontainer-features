#!/bin/bash

# Runs `devcontainer features test` on the repository with the given
# options. Unless they name features with -f, it names the features in
# src/: without -f the CLI takes every entry under test/ as a feature,
# including hidden or untracked ones such as test/.claude, and fails on
# them.
#
# Usage: scripts/test-features.sh [option...]

set -euo pipefail

# The CLI tests the current directory when not given a project folder.
cd "$(dirname "$0")/.."

for arg in "$@"; do
    case $arg in
        -f | -f=* | --features | --features=*) exec devcontainer features test "$@" ;;
        *) ;;
    esac
done

features=()
for json in src/*/devcontainer-feature.json; do
    feature=${json#src/}
    features+=("${feature%/*}")
done
exec devcontainer features test "$@" -f "${features[@]}"
