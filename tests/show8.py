import sys,re
from run import *
import io,contextlib
def body(n,v):
    out=[]
    for l in open(f't/{n}{v}/o',errors='replace'):
        l=re.sub(r'^\d\d:\d\d:\d\d ','',l.rstrip('\n')).rstrip()
        if v=='4':
            if l.startswith('/'): out.append(l[1:])
        elif not re.match(r'HHC|GR\d|/\(|\s+(tid|With|Using|Built|Run)|GR|\s+PSW|psw|PSW=|quit|ipl|devinit|ext$|R:|K:|FP',l): out.append(l)
    i=next(i for i,l in enumerate(out) if l.startswith('PICO/OS  P')); return [re.sub(r'\d\d:\d\d:\d\d','T',l) for l in out[i:]]
for n in sys.argv[1:]:
    a,b=body(n,'3'),body(n,'4'); f=lambda x:[l for l in x if l and not l.startswith('It was')]
    print('#####',n,'same:',f(a)==f(b)); print('\n'.join(b))
    if f(a)!=f(b):
        import difflib; print('\n'.join(difflib.unified_diff(f(a),f(b),lineterm='',n=1)))
