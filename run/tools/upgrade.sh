#!/bin/sh
# upgrade.sh: bring the files of an older PICO/OS into this one
# Usage: sh tools/upgrade.sh old-folder
# If you unpacked a newer PICO/OS over the old one: sh tools/upgrade.sh
tools=$(cd "$(dirname "$0")" && pwd) || exit 1
here=$tools/../system
if [ $# -eq 0 ] && [ -f "$here/system.disk" ]; then
    old=$here
elif [ $# -eq 1 ]; then
    old=$1
else
    echo "Type the folder of your old PICO/OS too, like this:"
    echo "  sh tools/upgrade.sh ../old-pico-os"
    exit 1
fi
[ -d "$old/system" ] && old=$old/system
[ -d "$old" ] && old=$old/system.disk
if [ ! -f "$old" ] || [ "$(wc -c <"$old")" -ne 2097152 ]; then
    echo "There is no PICO/OS disk there. This file is missing: $old"
    exit 1
fi
[ -f "$here/system.disk" ] &&
    { cp "$here/system.disk" "$here/before-upgrade.disk" || exit 1; }
# If a newer PICO/OS was unpacked over the old one, the disk is here already
[ "$old" -ef "$here/system.disk" ] || cp "$old" "$here/system.disk" || exit 1
echo "Hercules does the rest by itself, in about a minute. Wait until you"
echo "read:  THE UPGRADE IS DONE"
sleep 3
HERCULES_RC=upgrade.rc exec sh "$tools/pico-os.sh"
