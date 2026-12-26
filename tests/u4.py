from t3 import *
v=sys.argv[1]; port=5500+int(v)
def ld(f,n,k='ascii'): return f'devinit 000c {f} {k}\npause 0\n/load {n}\npause 1\n'
rc='ipl 000c\npause 2\n/install\npause 1\n/halt\npause 1\nipl 120\npause 3\n/adduser dave\npause 1\n/adduser eve\npause 1\n'
rc+=ld('messages.txt','pico1.messages.text')+ld('rexx.deck','pico1.rexx.prog','ebcdic')
for s in('hello','primes','letter'): rc+=ld(s+'.rexx',f'pico1.{s}.rexx')
rc+='/user dave\npause 1\n'
for s in('loop','outer','ask','ask2','paper','badsum'): rc+=ld(s+'.rexx',f'{s}.rexx')
rc+=ld('rx1.job','rx1.job')+'/submit rx1\npause 3\n/submit rx1 explain\npause 3\n/rexx outer\npause 3\next\npause 1\n/time\npause 1\n/echo READY\npause 32\n/log 45\npause 1\n/halt\npause 1\nquit\n'
h=H('u4',v,rc,port,'m15.disk'); la=open(f't/u4{v}/a','w')
def upto(s):
    import re
    for i in range(110):
        try: 
            if re.search(r'(?m)^(..:..:.. /)?'+s+'$',open(f't/u4{v}/o',errors='replace').read()): return
        except OSError: pass
        time.sleep(.4)
    print('no',s)
upto('READY'); a=T(port,la)
for x in['dave','pass1','pass1','rexx hello','rexx primes 5','','rexx ask','dave d','','','explain','rexx badsum','explain','','rexx letter','Alice','Dave','Hello','','save w.rexx',"say 'a' || 'b' (1 | 0) \\\\1",'.','rexx w','show w.rexx']: a.do(x,wait=.5)
a.do('rexx outer'); a.c('Reset()'); a.c('PA(1)'); time.sleep(1); a.show('stopped'); a.do('time')
a.do('rexx outer'); a.c('Disconnect()'); time.sleep(1); a=T(port,la); a.show('back'); time.sleep(1)
for x in['eve','pass2','pass2','rexx dave.hello.rexx','rexx dave.w.rexx','rexx w','rexx hello','logoff']: a.do(x,wait=.4)
h.p.wait()
