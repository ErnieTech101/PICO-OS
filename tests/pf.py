from t3 import *
v=sys.argv[1]; port=5800+int(v)
def ld(f,n): return f'devinit 000c {f} ascii\npause 1\n/load {n}\npause 1\n'
open('talk.rexx','w').write("do forever\n say 'talk' time()\n 'WAIT 1'\nend\n"); open('work.rexx','w').write("do i=1 to 4000\n x=i*i\nend\nsay 'work is done' i\n")
rc='ipl 000c\npause 2\n/install\npause 1\n/halt\npause 1\nipl 120\npause 3\n/adduser dave\npause 1\n/user dave\npause 1\n'+''.join(ld(s+'.rexx',s+'.rexx') for s in('loop','outer','talk','work'))+'/echo READY\npause 48\n/rexx loop\npause 3\next\npause 1\n/time\npause 1\n/halt\npause 1\nquit\n'
h=H('pf',v,rc,port,'m18.disk'); la=open(f't/pf{v}/a','w')
import re
for i in range(90):
    if re.search(r'(?m)^(..:..:.. /)?READY',open(f't/pf{v}/o',errors='replace').read() if os.path.exists(f't/pf{v}/o') else ''): break
    time.sleep(.4)
a=T(port,la)
def pf(n,w=.7): r=a.c(f'PF({n})'); time.sleep(w); a.show(f'PF{n} {r[1]}')
for x in['dave','pass1','pass1','help']: a.do(x,wait=.6)
a.do('',wait=.4); pf(4)
a.do('rexx loop',wait=1.8); pf(3); a.do('time',wait=.5)
a.do('rexx loop',wait=1.8); a.do('hello there',wait=.5); pf(5); pf(4); pf(3); a.do('time',wait=.5)
a.do('rexx outer',wait=1.8); pf(3); a.do('time',wait=.5)
a.do('rexx talk',wait=4.2); pf(3,1.8); a.do('time',wait=.5)
a.do('rexx work',wait=4); a.do('rexx loop',wait=1.8); a.c('PA(1)'); time.sleep(.6); a.show('PA1'); pf(12); pf(3)
a.do('run guess',wait=.6); a.do('50',wait=.6); pf(3)
h.p.wait()
