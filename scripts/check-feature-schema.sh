#!/bin/bash

# Validates each feature's devcontainer-feature.json against the
# Features schema, and fails for a directory under src/ without one.
#
# devContainerFeature.schema.json next to this script is an unchanged
# copy of schemas/devContainerFeature.schema.json in devcontainers/spec
# at 1b2baddb5f1071ca0e8bcb7eb56dbc9d3e4a674f, the latest change to that
# file as of 2026-12-08. devcontainers/action v1.4.4 bundles the same
# schema, and release.yaml validates with the action before publishing,
# so the copy must match the pinned action's schema. Renovate's PRs for
# the action carry a reminder to compare them. When they differ, copy
# the file from devcontainers/spec at the commit that matches the
# action's schema, and update the commit and the date here.
#
# This doesn't use devcontainers/action because the action reads the
# workflow's event payload when it loads, and in the parallel group in
# checks.yaml another step can be rewriting that file.
#
# Usage: scripts/check-feature-schema.sh

set -euo pipefail

schema=scripts/devContainerFeature.schema.json
failed=0

cd "$(dirname "$0")/.."

shopt -s nullglob
dirs=(src/*/)
if (( ${#dirs[@]} == 0 )); then
    echo "::error::No feature directories found under src/"
    exit 1
fi

jsons=()
for dir in "${dirs[@]}"; do
    json=${dir}devcontainer-feature.json
    if [[ -f "$json" ]]; then
        jsons+=("$json")
    else
        echo "::error::$dir has no devcontainer-feature.json"
        failed=1
    fi
done

# Without instance arguments, jsonschema would validate every JSON file
# under the current directory instead.
if (( ${#jsons[@]} > 0 )); then
    # --continue reports every invalid file, not only the first.
    jsonschema validate --continue "$schema" "${jsons[@]}" || failed=1
fi

exit "$failed"
