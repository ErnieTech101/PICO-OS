python3 mkrexx.py; bash asm.sh rexx.gen; python3 mkprog.py rexx.gen.img rexx.deck; for x in asm lst; do cp rexx.gen.$x gx/rexx.$x; done
