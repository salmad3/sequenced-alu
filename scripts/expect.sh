#!/bin/sh
# Fail closed if a simulator silently ignores the sweep generic or stops early.
set -eu
case "$1" in
    matrix) expected='Phase/control matrix passed 2304 cases' ;;
    sweep) expected='Registered manual sweep passed 2097152 vectors' ;;
    *) echo 'usage: expect.sh matrix|sweep command ...' >&2; exit 2 ;;
esac
log="$1.log"
shift
status=0
"$@" > "$log" 2>&1 || status=$?
cat "$log"
if [ "$status" -ne 0 ]; then exit "$status"; fi
if [ "$(grep -Fc "$expected" "$log")" -ne 1 ]; then
    echo "Missing or duplicate completion record. Expected '$expected'." >&2
    exit 1
fi
