"""Run every program in guide.md on PICO/OS, and keep the real screens.

Usage: python3 manual/rexx/examples.py

Needs Linux, Hercules 3.x and s3270, and takes about a minute. It works on
copies, so run/ is not changed. The screens go to shots.json, which build.py
puts in the page.
"""
import json
import multiprocessing as mp
import os
import re
import shutil
import subprocess
import tempfile
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
RUN = HERE.parent.parent / 'run'
WORK = tempfile.mkdtemp()
class Rig:
    def __init__(s,progs,k,port):
        shutil.rmtree(k,ignore_errors=True); shutil.copytree(RUN,k); s.k=k; w=k+'/system'
        shutil.copy(w+'/fresh.disk',w+'/system.disk'); os.makedirs(k+'/printer',exist_ok=True)
        c=re.sub(r'(?m)^CNSLPORT.*\n','',open(w+'/hercules.cnf').read()); open(w+'/hercules.cnf','w').write(f'CNSLPORT {port}\n'+c)
        rc='ipl 120\npause 3\n'
        for n,t in progs.items():
            fn,ty=(n.split('.')+['rexx'])[:2]
            open(f'{w}/{fn}.{ty}','w').write(t); rc+=f'devinit 000c {fn}.{ty} ascii\n/load guest.{fn}.{ty}\npause 1\n'
        open(w+'/s.rc','w').write(rc)
        s.h=subprocess.Popen(['hercules','-d','-f','hercules.cnf'],cwd=w,env={**os.environ,'HERCULES_RC':'s.rc'},stdin=subprocess.DEVNULL,stdout=open(k+'/log','w'),stderr=subprocess.STDOUT)
        time.sleep(5+1.05*len(progs))
        s.p=subprocess.Popen(['s3270','-model','4'],stdin=subprocess.PIPE,stdout=subprocess.PIPE,text=True,errors='replace')
        for i in range(30):
            if s.c(f'Connect(localhost:{port})')[1]: break
            time.sleep(.5)
        s.c('Wait(5,InputField)'); time.sleep(.5)
        s.enter('guest'); s.enter('guest')
    def c(s,x):
        s.p.stdin.write(x+'\n'); s.p.stdin.flush(); o=[]
        while 1:
            l=s.p.stdout.readline().rstrip('\n')
            if l in('ok','error',''): return o,l=='ok'
            o.append(l[6:] if l.startswith('data: ') else l)
    def scr(s): return [x.rstrip() for x in s.c('Ascii()')[0]]
    def key(s,k,w=.8): s.c(k+'()'); time.sleep(w)
    def enter(s,t,w=.8):
        if t: s.c('String("%s")'%t.replace('\\','\\\\').replace('"','\\"'))
        s.key('Enter',w)
    def run(s,cmd,inputs=(),w=1.0):
        s.key('PF(4)',.4); s.enter(cmd,w)
        for i in inputs: s.enter(i,.7)
        o=s.scr(); b=o[2:-2]
        while b and b[-1] in('',' >'): b.pop()
        s.last=o
        return '\n'.join(b)
    def close(s): s.p.kill(); s.h.kill()

S=open(HERE/'guide.md').read()
P={n:t for n,t in re.findall(r'```(?:rexx|text) (\S+)\n(.*?)```',S,re.S)}
bad=[(n,len(l)) for n,t in P.items() for l in t.split('\n') if len(l)>72]; assert not bad,bad
# the tables of "You write | You get" become one test program
E_=re.findall(r'^\| `(.+?)` \| `(.+?)` \|',S,re.M)[:-1]+[('1 / 3','0.333333333'),('TRUNC(2 / 3, 2)','0.66'),("RIGHT(7, 3, '0')",'007')]
K=dict(P); K['chk']=''.join(f"SAY {e}\n" for e,_ in E_); K['notes.text']='Call Fred about the tape drive.\n'
K['chk2']="x=2;y=3\nadult=(20>=18);if adult then say 'ok1'\nsay \\(2=3)\nsay (1=0)|(1=1)\nIF 1=1 THEN SAY 'yes' ELSE SAY 'no'\nif 0 then say 'a'; else say 'b'\nwho='ANNA';phone.who=5;say phone.ANNA\nscore.=0;say score.9\nPULL . second .\nsay second\n/* c */ say 5,\n 'z'\nsya\nsay 'on'\nsay ('Ab'='AB') (' a '='a') (1&0)\nsay ((1=1)\\=(1=2))\n"
M=list(re.finditer(r'\[\[(run|quiz|job|paper|explain)\|([^\]]*)\]\]',S))
def work(w):
    out={}; need={m[2].split('|')[0] for m in M[w::4]}|{'average','backup','notes.text'}|({'chk','chk2'} if w==3 else set())
    r=Rig({n:t for n,t in K.items() if n in need or n.split('.')[0] in need},f'{WORK}/w{w}',3380+w)
    for m in M[w::4]:
        k,a=m[1],m[2].split('|')
        if k=='run': o=r.run(('rexx %s %s'%(a[0],a[1])).strip(),a[2].split('/') if a[2] else ())
        elif k=='quiz':
            o=r.run(f'rexx {a[0]} {a[1]}')
            for i in range(int(a[1])):
                x,y=re.findall(r'is (\d+) times (\d+)',o)[-1]; r.enter(str(int(x)*int(y)+(i==1))); b=r.scr()[2:-2]
                while b[-1] in('',' >'): b.pop()
                o='\n'.join(b)
        elif k=='job': o=r.run('submit '+a[0],w=2.5)
        elif k=='paper': r.run('rexx '+a[0],w=2); o=open(r.k+'/printer/printer.txt').read().replace('\f','').rstrip().split('\n'); o='\n'.join(x.rstrip() for x in o).strip('\n')
        else: r.run('rexx average'); o=r.run('explain')
        o='\n'.join(x[1:] if x[:1]==' ' and k!='paper' else x for x in o.split('\n'))
        out[m[0]]=o; pass
    if w==3:
        c=[x[1:] for x in r.run('rexx chk',w=2).split('\n')][1:]
        for (e,v),g in zip(E_,c): print('ok ' if v==g else 'BAD',e,'->',g)
        assert len(c)==len(E_)
        print(r.run('rexx chk2',['one two three']))
        for s in('rexx hello','rexx letter'): print(r.run(s))
        r.key('PF(3)',1)
    r.close(); json.dump(out,open(f'{WORK}/out{w}.json','w'))
import multiprocessing as mp
ps=[mp.Process(target=work,args=(w,)) for w in range(4)]
[p.start() for p in ps]; [p.join() for p in ps]; assert not any(p.exitcode for p in ps)
out={}; [out.update(json.load(open(f'{WORK}/out{w}.json'))) for w in range(4)]; assert len(out)==len(M)
json.dump(out,open(HERE/'shots.json','w'))

