#!/bin/sh
# pico-os.sh: start Hercules, which then starts PICO/OS (Linux, macOS)
cd "$(dirname "$0")" || exit 1
if ! command -v hercules >/dev/null; then
    echo "Hercules was not found. START-HERE.txt says where to get it."
    exit 1
fi
# The hours between your clock and Greenwich
PICOTZ=$(date +%z)
export PICOTZ
if [ -z "$HERCULES_RC" ] && [ -f hercules.rc ]; then
    HERCULES_RC=hercules.rc
    export HERCULES_RC
fi
exec hercules -f hercules.cnf
