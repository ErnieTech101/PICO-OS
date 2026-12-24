from t3 import *
def go(v):
    port=5000+int(time.time())%4000+int(v)*10
    rc='pause 1\nipl 000c\npause 1\n/install\npause 1\n/halt\npause 1\nipl 120\npause 2\ndevinit 000c paper.job ascii\n/load paper.job\npause 45\nquit\n'
    log=open(f't/g{v}.txt','w'); h=H('g',v,rc,port,disk='m12.disk'); time.sleep(9); a=T(port,log,model='4'); a.c('Set(aidWait,true)'); time.sleep(.5)
    for x in ('print demo.job','edit notes','one'): a.do(x,wait=.5)
    a.do('','PF(3)',wait=.5); a.do('print notes',wait=.5); a.do('submit paper',wait=1); a.do('explain',wait=.5); a.do('print pico1.log',wait=.5); a.do('halt',wait=1); h.p.terminate(); h.p.wait()
import threading
ts=[threading.Thread(target=go,args=(v,)) for v in '34']; [x.start() for x in ts]; [x.join() for x in ts]
