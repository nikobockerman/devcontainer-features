#!/bin/bash

# Fails when a feature under src/ has changed since the release of its
# current version, so the change needs a version bump.
#
# The release publishes only versions that aren't published yet: the
# devcontainer CLI skips an existing version with a warning. A change
# merged without a bump would never reach users. Each release tags the
# released commit feature_<id>_<version>. A feature's version must not
# be lower than its latest release. If the version has a tag, the
# feature must still match that tag. A version without a tag is
# unreleased, so the feature may keep changing until its release.
#
# Versions are compared with sort -V, which is right for the plain
# MAJOR.MINOR.PATCH versions used here but would put a pre-release such
# as 2.0.6-rc.1 after 2.0.6.
#
# README.md is left out because the release generates it, and NOTES.md
# because it only feeds README.md. Edits to them need no release.
#
# Compares the release tags with the checked-out files, so it needs the
# tags and their commits. A shallow clone works when it fetched the
# tags, as the checkout in checks.yaml does.
#
# Usage: scripts/check-feature-versions.sh

set -euo pipefail

failed=0

error() {
    echo "::error::$*"
    failed=1
}

cd "$(dirname "$0")/.."

tags=$(git tag --list 'feature_*')
if [[ -z "$tags" ]]; then
    echo "::error::No feature_* release tags found. Fetch the tags first."
    exit 1
fi

for json in src/*/devcontainer-feature.json; do
    dir=${json%/*}
    id=$(jq -r .id "$json")
    version=$(jq -r .version "$json")
    tag=feature_${id}_${version}

    latest=$(git tag --list "feature_${id}_*" | sed "s/^feature_${id}_//" |
        sort -V | tail -n 1)
    if [[ -z "$latest" ]]; then
        echo "$id $version: never released"
        continue
    fi

    highest=$(printf '%s\n' "$latest" "$version" | sort -V | tail -n 1)
    if [[ "$highest" != "$version" ]]; then
        error "$id $version is lower than its latest release $latest." \
            "Bump the version in $json above $latest."
        continue
    fi

    if ! git rev-parse --quiet --verify "refs/tags/$tag" >/dev/null; then
        echo "$id $version: unreleased, newer than $latest"
        continue
    fi

    # Exits 1 for changes, and above 1 when it couldn't compare, such as
    # in a shallow clone without the tag's commit.
    status=0
    git diff --quiet "$tag" -- "$dir" \
        ":(exclude)$dir/README.md" ":(exclude)$dir/NOTES.md" ||
        status=$?
    case $status in
        0) echo "$id $version: released, unchanged" ;;
        1)
            error "$id $version is released, but $dir has changed since." \
                "Bump the version in $json."
            ;;
        *)
            echo "::error::Could not compare $dir with $tag"
            exit "$status"
            ;;
    esac
done

exit "$failed"
