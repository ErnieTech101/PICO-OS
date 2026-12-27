#!/bin/sh
# upgrade.sh: bring the files of an older PICO/OS into this one
# Usage: sh upgrade.sh old-folder
if [ $# -ne 1 ]; then
    echo "Type the folder of your old PICO/OS too, like this:"
    echo "  sh upgrade.sh ../milestone-17"
    exit 1
fi
old=$1
[ -d "$old" ] && old=$old/system.disk
if [ ! -f "$old" ] || [ "$(wc -c <"$old")" -ne 2097152 ]; then
    echo "There is no PICO/OS disk there. This file is missing: $old"
    exit 1
fi
here=$(cd "$(dirname "$0")" && pwd) || exit 1
if [ "$old" -ef "$here/system.disk" ]; then
    echo "That is this folder. Give the one that you used before."
    exit 1
fi
[ -f "$here/system.disk" ] && [ ! -f "$here/fresh.disk" ] &&
    cp "$here/system.disk" "$here/fresh.disk"
cp "$old" "$here/system.disk" || exit 1
echo "Hercules does the rest by itself, in about a minute. Wait until you"
echo "read:  THE UPGRADE IS DONE"
sleep 3
HERCULES_RC=upgrade.rc exec sh "$here/pico-os.sh"
