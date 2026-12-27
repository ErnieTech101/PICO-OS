import sys
L=open(f't/{sys.argv[1]}/a').read().split('---- ')
for sc in L[1:]:
    l=[x.rstrip() for x in sc.split('\n')]; i=max([k for k,x in enumerate(l) if x.startswith(' > ') ],default=len(l))
    e=[x for x in l[i:-4] if x]
    if e and e[-1].strip()=='>': e=e[:-1]
    print('\n'.join(e))
