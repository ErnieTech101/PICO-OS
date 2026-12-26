# fcmp.py old new: do the files that are not of the system still hold the same?
import sys,struct
def rd(p):
    d=open(p,'rb').read(); L=d[56*512:72*512]; o={}
    for i in range(1,128):
        e=L[i*64:i*64+64]
        if e[0]==0: continue
        n=e[:44].decode('cp037').strip(); st=struct.unpack('>I',e[44:48])[0]; o[n]=(e,st)
    return d,o
d1,a=rd(sys.argv[1]); d2,b=rd(sys.argv[2]); bad=0;n=0
for k,(e,st) in a.items():
    if k.startswith('PICO1') and k!='PICO1.USERS': continue
    if k not in b: print('LOST',k); bad+=1; continue
    e2,s2=b[k]; blk=struct.unpack('>H',e[48:50])[0]; by=struct.unpack('>I',e[52:56])[0] 
    n+=1; ok=d1[st*512:st*512+min(blk*512,by)]==d2[s2*512:s2*512+min(blk*512,by)]
    if not ok: bad+=1; print('CHANGED',k,st,s2,blk,by)
    if s2<130: bad+=1; print('LOW',k,s2)
print(sys.argv[2],n,'files',bad,'bad')
