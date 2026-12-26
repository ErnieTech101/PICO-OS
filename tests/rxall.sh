# rxall.sh files: all of them on both versions
for f in $*; do python3 rx.py 3 $f >/tmp/r3$f & python3 rx.py 4 $f >/tmp/r4$f & done; wait
for f in $*; do head -c 2500 /tmp/r3$f; echo; tail -c 1200 /tmp/r4$f; done
