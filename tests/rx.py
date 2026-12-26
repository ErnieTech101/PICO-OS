# rx.py: run REXX programs on PICO/OS and compare what they say
from t3 import *
import re
T=open(sys.argv[2] if len(sys.argv)>2 else 'rx1.txt').read().split('=====\n')[1:]
v=sys.argv[1]; tag=os.path.basename(sys.argv[2] if len(sys.argv)>2 else 'rx1.txt')[:3]
c=['ipl 000c','/format yes','/install','devinit 000c rexx.deck ebcdic','/load pico1.rexx.prog']+(['devinit 000c messages.txt ascii','/load pico1.messages.text','pause 3'] if len(sys.argv)>3 else [])
tests=[]
for i,t in enumerate(T):
    head,src,exp=re.split(r'(?m)^-----\n',t); name=f'T{i:02}'
    open(f'{tag}{name}.rexx','w').write(src)
    lines=head.strip('\n').split('\n'); tests.append((name,lines,exp))
    c+=[f'devinit 000c {tag}{name}.rexx ascii',f'/load {name}.rexx','/echo ==='+name]+['/'+l.replace('@',name).replace('<empty>','') for l in lines]
c+=['/echo ===','/halt']
rc=''.join(x+'\npause %s\n'%(3 if 'ipl' in x else 0 if 'devinit' in x else 1) for x in c)+'quit\n'
h=H(tag,v,rc,5400+int(v),'blank.disk'); h.p.wait()
for f in glob.glob(tag+'T*.rexx'): os.remove(f)
o=open(f't/{tag}{v}/o',errors='replace').read()
o=re.sub(r'(?m)^\d\d:\d\d:\d\d ','',o); o=re.sub(r'(?m)^HHC\S+ ?.*\n','',o) if v=='4' else re.sub(r'(?m)^HHC.*\n','',o)
open(f't/{tag}{v}/clean','w').write(o)
P=re.split(r'(?m)^[^\n]*echo ===',o)[1:]; assert len(P)==len(tests)+1
bad=0
for (n,l,e),p in zip(tests,P):
    got=[x.rstrip() for x in p.split('\n')]
    k=[i for i,x in enumerate(got) if x.strip('/ ').startswith('==='+n)]
    got=got[k[0]+1 if k else 1:]
    if v=='4': got=[x[1:] for x in got if x.startswith('/')]
    got=[re.sub(r'^PICO> ?|^=> ?','',x) for x in got if x.strip() and not x.startswith('/(') and 'devinit' not in x and x.strip()!='>' and 'PDS008I' not in x and 'pause' not in x]
    g='\n'.join(got).strip('\n'); e=e.strip('\n')
    if g!=e: bad+=1; print('##',n,l,'\n-- got\n'+g+'\n-- expected\n'+e)
print(v,tag,len(tests),'tests',bad,'different')
