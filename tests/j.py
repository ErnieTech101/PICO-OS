from t3 import *
import threading
def go(v,m):
    port=5000+int(time.time())%4000+int(v)*10+m
    log=open(f't/j{v}{m}.txt','w'); h=H(f'j{m}',v,'pause 1\nipl 000c\npause 2\ndevinit 000c edithelp.txt ascii\n/load pico1.edit.text\npause 70\nquit\n',port)
    time.sleep(5); a=T(port,log,model=str(m)); a.c('Set(aidWait,true)'); time.sleep(1); W=.3; b=22 if m==2 else 41
    res=[]
    def k(want,text,key='PF(12)'):
        s=a.do(text,key,wait=W); p=a.c('Query(Cursor)')[0]; res.append((text,key,p,want))
    a.do('edit new',wait=.5)
    k('cmd','')                       # empty new line stays
    k('3 8','')                      
    k('4 8','one','Enter'); k('5 8','two','Enter'); k('cmd','three'); k('5 13','')
    a.c('MoveCursor(3,10)'); k('cmd',''); k('3 10','')
    a.c(f'MoveCursor({b},3)'); k('cmd','find two','Enter') ; k('cmd',''); k('4 x','')
    a.c('MoveCursor(3,1)'); k('cmd','zz'); k('3 x',''); k('cmd','');  k('cmd','reset','Enter')
    k('back',''); k('cmd',''); k('cmd','2','Enter'); k('text','')
    k('x','','PF(1)'); k('cmd','','Enter'); k('text','');k('end','','PF(3)'); a.do('show new'); a.do("edit demo.job",wait=.6); k('dn','','PF(8)'); a.c(f'MoveCursor({b},3)'); k('t','')
    a.do('','PF(3)')
    h.p.terminate(); print(v,m,*res,sep='\n ')
ts=[threading.Thread(target=go,args=x) for x in (('3',2),('3',4),('4',2),('4',4))]; [x.start() for x in ts]; [x.join() for x in ts]
