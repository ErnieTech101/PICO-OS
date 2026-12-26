#!/bin/bash
cd "/tmp/w/$1"; shift
env -i HOME=/tmp/w PATH=/usr/bin:/bin WINEDEBUG=-all WINEPREFIX=/tmp/w/pfx timeout 40 wine cmd /c "$@" 2>&1 | tr -d '\r' | tail -${N:-25}
