from t3 import *
import threading,shutil as sh
def go(v):
    port=4000+int(time.time())%5000+int(v)
    ld=lambda f,n,t='ascii':f'devinit 000c {f} {t}\n/load {n}\npause 1\n'
    rc='pause 1\nipl 000c\npause 2\n'+ld('edithelp.txt','pico1.edit.text')+ld('big.txt','big.text')+ld('hello.deck','hello','ebcdic')+'/edit notes\n/logoff\npause 100\nquit\n'
    log=open(f't/g{v}.txt','w'); h=H('g',v,rc,port); sh.copy('big.txt',h.k)
    t0=time.time(); time.sleep(1); a=T(port,log); a.c('Set(aidWait,true)'); time.sleep(9)
    W=.15
    def num(r,c): a.c(f'MoveCursor({r},1)'); a.c(f'String("{c}")')
    def cmd(c): a.c('MoveCursor(22,3)'); a.c('EraseEOF()'); a.do(c,wait=W)
    for c in ('edit','edit hello.prog','edit pico1.core','edit pico1.log','edit a..b','edit big'): a.do(c,wait=.3)
    num(4,'x'); a.do('',wait=W); num(4,'dd'); a.do('',wait=W); num(4,'zz'); a.do('',wait=W); cmd('reset')
    num(4,'a'); a.do('',wait=W); cmd('reset')
    num(4,'dd'); a.do('','PF(3)',wait=W); cmd('reset'); num(2,'d'); a.do('',wait=W); cmd('reset'); num(4,'mm'); num(8,'mm'); num(6,'a'); a.do('',wait=W); cmd('reset')
    num(4,'r9900'); a.do('',wait=W); num(4,'r9000'); a.do('',wait=1); a.do('bottom',wait=W); cmd('save'); cmd('foo'); cmd('find'); cmd('300'); cmd("change xxx yyyyyyyyyyyyyyyyyyyyyyyyyy")
    cmd('cancel'); a.do('list',wait=.3); a.do('edit',wait=.5); cmd("change row LINE all"); cmd('4'); num(4,'d9000');a.do('',wait=1)
    a.c('Quit()'); 
    a=T(port,log); a.c('Set(aidWait,true)'); time.sleep(1); a.show('reconnected'); a.do('edit notes',wait=.3); a.do('edit',wait=.3); 
    a.c('Set(aidWait,false)'); a.do('','Clear',wait=.5); a.do('','PA(2)',wait=.5); a.do('','PF(3)',wait=1); a.do('edit empty'); a.do('',"PF(3)"); a.do('list'); h.p.terminate()
ts=[threading.Thread(target=go,args=(v,)) for v in sys.argv[1]]; [x.start() for x in ts]; [x.join() for x in ts]
