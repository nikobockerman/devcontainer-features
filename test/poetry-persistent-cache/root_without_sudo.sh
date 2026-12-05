#!/bin/bash

# shellcheck source=/dev/null
source dev-container-features-test-lib
# shellcheck source=SCRIPTDIR/checks-lib.sh
source "$(dirname "$0")/checks-lib.sh"

uid=$(id -u)
check "scenario runs as root" test "$uid" = 0
check "scenario image has no sudo" test -z "$(command -v sudo || true)"

check_feature_setup

reportResults
