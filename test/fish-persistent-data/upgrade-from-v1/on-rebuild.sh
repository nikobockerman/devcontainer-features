#!/bin/bash

# shellcheck source=SCRIPTDIR/../../../scripts/rebuild-lib.sh
source "$(dirname "$0")/rebuild-lib.sh"

mountpoint=/mnt/fish-persistent-data
history=$HOME/.local/share/fish/fish_history
entry() {
    echo "echo after-upgrade-$1-$REBUILD_TOKEN"
}

check "1.x subdirectory is removed" test ! -e "$mountpoint/fish"
target=$(readlink "$HOME/.local/share/fish")
check "fish data dir links to the volume root" test "$target" = "$mountpoint"
check "history from 1.x is present" \
    grep -qF -- "echo from-v1-$REBUILD_TOKEN" "$history"
for ((step = 1; step < REBUILD_STEP; step++)); do
    line=$(entry "$step")
    check "history from after upgrade $step is present" \
        grep -qF -- "$line" "$history"
done
line=$(entry "$REBUILD_STEP")
check "fish appends to the migrated history" \
    fish -c "history append '$line'"
check "history has the entry from after upgrade $REBUILD_STEP" \
    grep -qF -- "$line" "$mountpoint/fish_history"

report_results
