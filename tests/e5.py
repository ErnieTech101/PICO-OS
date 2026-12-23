from t3 import *
import threading
def go(v):
    port=5000+int(time.time())%4000+int(v)
    ld=lambda f,n,p=1,t='ascii':f'devinit 000c {f} {t}\n/load {n}\npause {p}\n'
    n=int(sys.argv[2])
    rc='pause 1\nipl 000c\npause 2\n'+ld('wide.txt','wide.text')+ld('many.txt','many.text')+''.join(ld('ok.txt',f'f{i}.text',.25) for i in range(n))+'/list\npause 100\nquit\n'
    log=open(f't/g{v}.txt','w'); h=H('g',v,rc,port)
    for f in('wide.txt','many.txt'): shutil.copy(f,h.k)
    open(h.k+'/ok.txt','w').write('hi\n')
    time.sleep(8+n*.26); a=T(port,log); a.c('Set(aidWait,true)'); time.sleep(1)
    W=.3
    def cmd(c): a.c('MoveCursor(22,3)'); a.c('EraseEOF()'); a.do(c,wait=W)
    a.do('edit wide',wait=.4); a.do('edit many',wait=.6); a.do('list',wait=.6);
    if n:
        for i in range(3): a.do('',wait=.6,show=False)
    a.do('edit new1',wait=.4); a.do('alpha',wait=W); cmd('save'); cmd('cancel'); a.do('del f1',wait=.4); a.do('delete f1',wait=.4); a.do('edit',wait=.4); a.do('','PF(3)',wait=.5); a.do('show new1',wait=.5)
    h.p.terminate()
ts=[threading.Thread(target=go,args=(v,)) for v in sys.argv[1]]; [x.start() for x in ts]; [x.join() for x in ts]
