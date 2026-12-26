# asm.sh name [options]: assemble and complain
python3 -W ignore ~/ext/satk/tools/asma.py -t s390 -d -i $1.img -l $1.lst $1.asm >$1.out 2>&1; grep -E "^\*\* " $1.lst; grep -hE "ERROR|rror:" $1.out | head
