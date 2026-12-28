#!/bin/sh
set -e

mount_point="/mnt/poetry-persistent-cache"
uid=$(id -u)
gid=$(id -g)

sudo() {
    if [ "$uid" -eq 0 ]; then
        "$@"
    else
        command sudo "$@"
    fi
}

# Prepare mounted volume permissions
sudo chown "$uid:$gid" "$mount_point"
