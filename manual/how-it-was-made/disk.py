"""Read a PICO/OS system disk from the outside, without PICO/OS. disk(path) gives everything on it.
Usage: python3 disk.py system.disk"""
import struct,sys
B=512; LIST=56; FIRST=130; KIND=['text','program','core','users']
def disk(path):
    d=open(path,'rb').read(); n=len(d)//B; L=d[LIST*B:LIST*B+8192]; F=[]
    for i in range(1,128):
        e=L[i*64:i*64+64]
        if not e[0]: continue
        start,kind,_,blocks,size,time,perm=struct.unpack('>IBBHIII',e[44:])
        F.append(dict(slot=i,name=e[:44].decode('cp037').strip(),start=start,kind=KIND[kind],blocks=blocks,bytes=size,time=time,perm=perm,raw=e.hex()))
    F.sort(key=lambda f:f['start'])
    used=set(range(FIRST))
    for f in F: used|=set(range(f['start'],f['start']+f['blocks']))
    full=[b for b in range(n) if any(d[b*B:b*B+B])]
    return dict(data=d,n=n,head=L[:64],files=F,used=used,full=set(full),left=[b for b in full if b not in used])
def runs(s):
    o=[]
    for b in sorted(s):
        if o and o[-1][1]==b-1: o[-1][1]=b
        else: o.append([b,b])
    return o
if __name__=='__main__':
    D=disk(sys.argv[1]); print('blocks',D['n'],'free',D['n']-len(D['used']),'files',len(D['files'])); print('heading',D['head'].hex(' ',4))
    for f in D['files']: print(f"{f['slot']:3} {f['name']:26}{f['start']:5}{f['blocks']:4}{f['bytes']:7} {f['kind']:8}{f['time']:08X} {f['perm']:08X} last {f['start']+f['blocks']-1}")
    print('leftovers in free blocks',runs(D['left'])); print('empty in used',runs(D['used']-D['full']))
