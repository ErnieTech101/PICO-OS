"""Run what guide.md shows on PICO/OS and keep the real screens in shots.json.
Usage: python3 manual/hardware/examples.py [folder of the pico-os repo]   (about 45 seconds; Hercules 3.x and s3270)"""
import json,os,re,shutil,subprocess,sys,tempfile,time
from pathlib import Path
HERE=Path(__file__).resolve().parent; RUN=Path(sys.argv[1] if len(sys.argv)>1 else HERE.parent.parent)/'run'
S=open(HERE/'guide.md').read(); PORT=3397
k=Path(tempfile.mkdtemp())/'run'; shutil.copytree(RUN,k); w=k/'system'; (k/'printer').mkdir(exist_ok=True)
shutil.copy(w/'fresh.disk',w/'system.disk')
cnf=open(w/'hercules.cnf').read(); open(w/'hercules.cnf','w').write(f'CNSLPORT {PORT}\n'+cnf)
open(w/'shopping.txt','w').write('Milk\nBread\nCoffee\n')
# the same order as in the guide, but the card IPL comes first, while the deck is in the reader
L=['ipl 00c','P3','/halt','ipl 120','P3','devinit 000c oops.deck ebcdic','/load pico1.oops.prog','/run oops','/log 8','devinit 000c shopping.txt ascii',
   '/load guest.shopping.text','/listds guest.shopping.text','/read 203','/read 0']
open(w/'s.rc','w').write(''.join(f'pause {x[1:]}\n' if x[0]=='P' else f'* >>>{x}\n{x}\npause 1\n' for x in L)+'* >>>end\n')
h=subprocess.Popen(['hercules','-d','-f','hercules.cnf'],cwd=w,env={**os.environ,'HERCULES_RC':'s.rc'},stdin=subprocess.DEVNULL,stdout=open(k/'log','w'),stderr=subprocess.STDOUT)
t0=time.time()
while '>>>end' not in open(k/'log',errors='replace').read(): assert time.time()-t0<60; time.sleep(.5)
O={}
for b in open(k/'log',errors='replace').read().split('* >>>')[1:]:
    ls=[x.rstrip() for x in b.split('\n')]; cmd=ls[0]
    O[cmd]='\n'.join([cmd]+[x for x in ls[2:] if x and x!='>' and not re.match(r'HHC|\s+PSW=000A|ipl ',x)])
p=subprocess.Popen(['s3270','-model','3'],stdin=subprocess.PIPE,stdout=subprocess.PIPE,text=True,errors='replace')
def c(x):
    p.stdin.write(x+'\n'); p.stdin.flush(); o=[]
    while 1:
        l=p.stdout.readline().rstrip('\n')
        if l in('ok','error',''): return o
        o.append(l.removeprefix('data: '))
def enter(t): c(f'String("{t}")'); c('Enter()'); time.sleep(1)
c(f'Connect(localhost:{PORT})'); c('Wait(5,InputField)'); time.sleep(.5); enter('guest'); enter('guest')
for cmd in dict.fromkeys(re.findall(r'\[\[(?:run|paper)\|([^|]*)\|',S)):
    c('PF(4)'); time.sleep(.4); enter(cmd); o=[x.rstrip() for x in c('Ascii()')][2:-2]
    while o and o[-1] in('',' >'): o.pop()
    O[cmd]='\n'.join(x[1:] if x[:1]==' ' else x for x in o)
O['paper']='\n'.join(x.rstrip() for x in open(k/'printer/printer.txt').read().replace('\r','').replace('\f','').split('\n')).strip('\n')
p.kill(); h.kill()
O['blk']=re.search(r'block (\d+)',O['listds shopping'])[1]; O['ncards']=str(os.path.getsize(w/'syscore.deck')//80)
O['cnf']='\n'.join(l for l in cnf.split('\n') if re.match(r'0\w{3} ',l))
assert O['blk']=='203' and 'Milk' in O['/read 203'],O['blk']
json.dump(O,open(HERE/'shots.json','w'),indent=1)
for a,b in O.items(): print('=====',a); print(b)
