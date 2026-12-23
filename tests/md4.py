from t3 import *
import threading
def go(v):
    port=5000+int(time.time())%4000+int(v)
    rc='pause 1\nipl 000c\npause 60\nquit\n'
    log=open(f't/g{v}.txt','w'); h=H('g',v,rc,port,disk='t/mk'+v+'/system.disk')
    time.sleep(4); a=T(port,log,model='4'); a.c('Set(aidWait,true)'); time.sleep(1); a.do('help'); a.do('show pico1.messages.text'); a.do('','Enter');a.do('','PF(3)'); a.do('list'); a.do('run hello'); a.do('edit pico1.messages.text'); a.do('','PF(8)'); a.do('','PF(1)'); a.do('',''"Enter"); a.do('','PF(3)'); a.do('submit demo',wait=2); a.do('','Clear'); a.do('guess',wait=1); a.do('run guess'); a.do('50'); a.c('Reset()'); a.do('','PA(1)'); a.do('logoff')
    h.p.terminate()
ts=[threading.Thread(target=go,args=(v,)) for v in '34']; [x.start() for x in ts]; [x.join() for x in ts]
