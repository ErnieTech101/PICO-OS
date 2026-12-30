"""Run every job in guide.md on PICO/OS, and keep the real screens.

Usage: python3 manual/pjl/examples.py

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
            fn,ty=(n.split('.')+['job'])[:2]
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
P={n if k=='job' else n+'.rexx':t for k,n,t in re.findall(r'```(job|rexx) (\S+)\n(.*?)```',S,re.S)}
bad=[(n,l) for n,t in P.items() for l in t.split('\n') if len(l)>72]; assert not bad,bad
# Later sections use the files of earlier ones, so each worker takes whole sections, in order
SEC={int(re.match(r'\d+',t)[0]):t for t in re.split(r'\n## ',S)[1:]}
MARK=re.compile(r'\[\[(run|do|paper)\|([^\]]*)\]\]')
WORKERS=[([1,2,3],[]),([4,5,6],[]),([7,8,9],['submit members','submit more'])]

def work(w):
    secs,first=WORKERS[w]; text=''.join(SEC[n] for n in secs); out={}
    need=set(re.findall(r'submit (\w+)',text+' '.join(first)))|({'askme.rexx'} if 8 in secs else set())
    r=Rig({n:t for n,t in P.items() if n in need},f'{WORK}/w{w}',3380+w)
    for c in first: r.run(c,w=1.5)
    for m in MARK.finditer(text):
        k,a=m[1],m[2].split('|')
        if k=='do': r.run(a[0]); continue
        if k=='run':
            o=r.run(a[0],a[1].split('/') if a[1] else (),w=2)
            o='\n'.join(x[1:] if x[:1]==' ' else x for x in o.split('\n'))
        else:                          # the last page in the printer
            o=[p for p in open(r.k+'/printer/printer.txt').read().replace('\r','').split('\f') if p.strip()][-1]
            o='\n'.join(x.rstrip() for x in o.split('\n')).strip('\n')
        assert m[0] not in out,m[0]; out[m[0]]=o
    r.close(); json.dump(out,open(f'{WORK}/out{w}.json','w'))

ps=[mp.Process(target=work,args=(w,)) for w in range(len(WORKERS))]
[p.start() for p in ps]; [p.join() for p in ps]; assert not any(p.exitcode for p in ps)
out={}; [out.update(json.load(open(f'{WORK}/out{w}.json'))) for w in range(len(WORKERS))]
assert len(out)==len([m for m in MARK.finditer(S) if m[1]!='do'])
json.dump(out,open(HERE/'shots.json','w'),indent=1)
