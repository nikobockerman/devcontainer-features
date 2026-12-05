#!/bin/bash

# shellcheck source=SCRIPTDIR/../../../scripts/rebuild-lib.sh
source "$(dirname "$0")/rebuild-lib.sh"

cd project || exit 1
cached_wheels() {
    find "$POETRY_CACHE_DIR" -name 'idna-*.whl' -exec stat -c '%i %Y %n' {} +
}

wheels_before=$(cat ../wheels-before)
venv_before=$(cat ../venv-before)

token=$(cat "$POETRY_CACHE_DIR/rebuild-token")
check "cache from before the rebuild is present" test "$token" = "$REBUILD_TOKEN"
wheels=$(cached_wheels)
check "cached wheel is the same file" test "$wheels" = "$wheels_before"
venv=$(poetry env info --path)
check "poetry uses the virtualenv from before the rebuild" test "$venv" = "$venv_before"
check "installed package is importable" poetry run python -c 'import idna'

# The reused virtualenv already has idna, so poetry install would not need the
# wheel. Without the virtualenv it has to install idna again.
check "remove the virtualenv" poetry env remove --all
check "poetry install into a new virtualenv" poetry install --no-interaction
wheels=$(cached_wheels)
check "poetry install reused the cached wheel" test "$wheels" = "$wheels_before"
check "package is importable from the new virtualenv" poetry run python -c 'import idna'

report_results
