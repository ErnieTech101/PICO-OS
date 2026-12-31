"""Run the examples of the guide on PICO/OS and keep the real screens in shots.json. Hercules 3.x, about 35 seconds.
Usage: python3 examples.py [folder of the pico-os repo]"""
import json,os,re,shutil,subprocess,sys,tempfile,time
from pathlib import Path
HERE=Path(__file__).resolve().parent; RUN=Path(sys.argv[1] if len(sys.argv)>1 else HERE.parents[1])/'run'
k=Path(tempfile.mkdtemp())/'run'; shutil.copytree(RUN,k); w=k/'system'; (k/'printer').mkdir(exist_ok=True)
shutil.copy(w/'fresh.disk',w/'system.disk')
cnf=open(w/'hercules.cnf').read(); open(w/'hercules.cnf','w').write('CNSLPORT 3398\n'+'\n'.join(l for l in cnf.split('\n') if not l.startswith('0040')))
L='''ipl 120|P3|/disk|/listds pico1.hello.rexx|/listds pico1.core|/read 0|/read 56|/read 57|/read 210|/sysstat storage
/copy pico1.hello.rexx guest.first.rexx|/listds guest.first.rexx|/append pico1.hello.rexx guest.first.rexx|/listds guest.first.rexx |/append pico1.hello.rexx guest.first.rexx|/listds guest.first.rexx  |/copy pico1.letter.rexx guest.second.rexx|/listds guest.second.rexx
/delete guest.first.rexx|y|/read 199|/mem 34f8|devinit 000c oops.deck ebcdic|/load pico1.oops.prog|/run oops|/explain psw 020A0000 800011DE|/halt'''.replace('\n','|').split('|')
open(w/'s.rc','w').write(''.join(f'pause {x[1:]}\n' if x[0]=='P' else f'* >>>{x}\n{x}\npause 1\n' for x in L)+'* >>>end\n')
h=subprocess.Popen(['hercules','-d','-f','hercules.cnf'],cwd=w,env={**os.environ,'HERCULES_RC':'s.rc'},stdin=subprocess.DEVNULL,stdout=open(k/'log','w'),stderr=subprocess.STDOUT)
t0=time.time()
while '>>>end' not in open(k/'log',errors='replace').read(): assert time.time()-t0<120; time.sleep(.5)
O={}
for b in open(k/'log',errors='replace').read().split('* >>>')[1:]:
    ls=[x.rstrip() for x in b.split('\n')]; key=ls[0]+(f' #{n}' if (n:=sum(q.split(' #')[0]==ls[0] for q in O)) else ''); O[key]='\n'.join([ls[0]]+[x for x in ls[2:] if x and x!='>' and not re.match(r'HHC|\s+PSW=000A|ipl ',x)])
h.kill()
json.dump(O,open(HERE/'shots.json','w'),indent=1)
for a,b in O.items(): print('=====',repr(a)); print(b)
