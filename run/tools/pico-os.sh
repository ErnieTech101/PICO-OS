#!/bin/sh
# pico-os.sh: start Hercules, which then starts PICO/OS (Linux, macOS)
cd "$(dirname "$0")/../system" || exit 1
if ! command -v hercules >/dev/null; then
    echo "Hercules was not found. README-1ST.txt says where to get it."
    exit 1
fi
# Your own disk begins as a copy of the fresh one
[ -f system.disk ] || cp fresh.disk system.disk || exit 1
mkdir -p ../printer
# The hours between your clock and Greenwich
PICOTZ=$(date +%z)
export PICOTZ
if [ -z "$HERCULES_RC" ] && [ -f hercules.rc ]; then
    HERCULES_RC=hercules.rc
    export HERCULES_RC
fi
exec hercules -f hercules.cnf
