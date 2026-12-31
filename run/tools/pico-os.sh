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
# A port inside this PC for the telephone line, another one for each start,
# so that two copies of PICO/OS do not get in each other's way
PICOLINE=$((20000 + $$ % 10000))
export PICOLINE
if [ -z "$HERCULES_RC" ] && [ -f hercules.rc ]; then
    HERCULES_RC=hercules.rc
    export HERCULES_RC
fi
exec hercules -f hercules.cnf
