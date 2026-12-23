from t3 import *
import threading
def files(p):
    d=open(p,'rb').read(); r={}
    for i in range(1,128):
        e=d[56*512+64*i:56*512+64*i+64]
        if e[0]: 
            s=int.from_bytes(e[44:48],'big'); n=int.from_bytes(e[52:56],'big'); r[e[:44].decode('cp037').strip()]=(s,n,e[56:60].hex(),d[s*512:s*512+n],e[50:52].hex())
    return r
def go(v):
    port=5000+int(time.time())%4000+int(v)
    rc='pause 1\nipl 000c\npause 2\n/list\npause 1\n/install\npause 1\n/list\npause 1\ndevinit 000c edithelp.txt ascii\n/load pico1.edit.text\npause 1\n/halt\npause 1\nipl 120\npause 2\n/submit demo\npause 1\n/run hello\npause 1\n/log 12\npause 60\nquit\n'
    log=open(f't/g{v}.txt','w'); h=H('g',v,rc,port,disk=DISK)
    time.sleep(16); a=T(port,log); a.c('Set(aidWait,true)'); time.sleep(1); a.do('edit demo.job'); a.do('','PF(12)');a.do('','PF(1)');a.do('');a.do('','PF(3)'); a.do('logoff'); h.p.terminate(); h.p.wait()
    A=files(DISK); B=files(h.k+'/system.disk')
    for n in A: print(v,n,A[n][0],B[n][0],A[n][4],B[n][4],'time',A[n][2]==B[n][2],'data',A[n][3]==B[n][3])
    s=sorted((x[0],x[0]+int(x[4],16)) for x in B.values()); print('overlap',[1 for a,b in zip(s,s[1:]) if a[1]>b[0]],s[:4])
DISK=sys.argv[1]
ts=[threading.Thread(target=go,args=(v,)) for v in '34']; [x.start() for x in ts]; [x.join() for x in ts]
