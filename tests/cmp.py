import re,difflib,sys
def b(d,g):
    out=[]
    for l in open(f'{d}/t/{g}3/o',errors='replace'):
        l=re.sub(r'\d\d:\d\d:\d\d|\d\d:\d\d\b','T',l.rstrip())
        l=re.sub(r'2026-..-..|^1.-.. |(Fri|Wednes)day *','D',l); l=re.sub(r'^ +\d+(  D.*(CORE|MESSAGES))',r'\1',l)
        if l and not re.match(r'HHC|GR\d|Running|Built|/\(|\s+(tid|With|Using)|It was|PSW|Failed|PSW|Regs',l): out.append(l)
    return out
for g in sys.argv[1:] or "".split():
    d=[l for l in difflib.unified_diff(b('../m14',g),b('.',g),lineterm='',n=0) if not l.startswith(('---','+++','@@'))]
    print('##',g,len(d)); print('\n'.join(d[:14]))
