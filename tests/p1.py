from t3 import *
import threading
def go(v):
    port=5000+int(time.time())%4000+int(v)*10
    log=open(f't/p{v}.txt','w'); rc='pause 1\nipl 000c\npause 2\n'
    for c in ['/print demo.job','/print pico1.messages.text','/print hello.prog','/print nothing','/print']: rc+=c+'\npause 1\n'
    rc+='devinit 000c prt.job ascii\npause 1\n/submit\npause 3\n/install\npause 1\n/halt\npause 1\nquit\n'
    h=H('p',v,rc,port,disk='m12.disk'); h.p.wait(60)
ts=[threading.Thread(target=go,args=(v,)) for v in '34']; [x.start() for x in ts]; [x.join() for x in ts]
