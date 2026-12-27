import sys   # screens without the repeated ones
L=open(f't/{sys.argv[1]}').read().split('---- '); last=''
for x in L:
    b='\n'.join(x.split('\n')[3:-3])
    if b!=last: print('----',x.split('\n')[0]); print('\n'.join(l for l in b.split('\n') if l.strip()))
    last=b
