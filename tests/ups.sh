# ups.sh "disk:version ...": upgrade.sh from an old disk, in a real terminal
export TZ=America/New_York   # so that the files on the disk do not look a day too new
for x in $*; do d=${x%:*}; v=${x#*:}; (k=t/up_$d$v; rm -rf $k; cp -r pkg $k; mkdir -p t/old_$d; cp $d.disk t/old_$d/system.disk
sed -i "1i CNSLPORT $((3400+v*100+${d#m}))" $k/hercules.cnf
PATH=/tmp/h$v:$PATH KEYS='/halt\r' python3 /tmp/pt/pt.py $k 92 sh upgrade.sh $PWD/t/old_$d > $k/out; echo "== $d $v: $(grep -c 'PDS008I' $k/out) saved, done $(grep -c 'UPGRADE IS DONE' $k/out)"; grep "^/*P[A-Z][A-Z][0-9]*[WES] \|MILESTONE\|PDS037" $k/out | grep -v ^PCS | sort | uniq -c | head -12 ) & done; wait
