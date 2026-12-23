from t3 import *
import threading,struct
def ent(d,name):
    for i in range(127):
        o=56*512+64*(i+1)
        for oo in range(56*512,72*512,4):
            if bytes(d[oo:oo+len(name)+1])==(name+' ').encode('cp037'): return oo
def go(v):
    port=5000+int(time.time())%4000+int(v)
    d=bytearray(open('t/full.disk','rb').read()); full=v=='4'
    o=ent(d,'DAVE.DEMO.JOB'); b=int.from_bytes(d[o+44:o+48],'big')*512; d[b]=95
    o=ent(d,'PICO1.MESSAGES.TEXT'); b=int.from_bytes(d[o+44:o+48],'big')*512; d[b:b+0x2cb7]=bytes(0x2cb7)
    if full: o=ent(d,'DAVE.F2.TEXT'); d[o+50:o+52]=(4096-int.from_bytes(d[o+44:o+48],'big')).to_bytes(2,'big')
    open(f't/x{v}.disk','wb').write(d)
    log=open(f't/g{v}.txt','w'); h=H('g',v,'pause 1\nipl 000c\npause 90\nquit\n',port,disk=f't/x{v}.disk')
    time.sleep(3); a=T(port,log); a.c('Set(aidWait,true)'); time.sleep(1)
    W=.3
    def cmd(c): a.c('MoveCursor(22,3)'); a.c('EraseEOF()'); a.do(c,wait=W)
    a.do('edit demo.job',wait=.4); a.do('edit pico1.messages.text',wait=.6); 
    for n in 'pq':
        a.do('edit '+n,wait=.4); a.do('alpha',wait=W); a.do('beta',wait=W); a.do('','PF(3)',wait=.5); cmd('save'); a.do('','PF(8)',wait=W); cmd('cancel'); a.do('list',wait=.5,show=False); [a.do('',wait=.4,show=False) for i in range(8)]; a.c('Reset()'); a.do('show '+n,wait=.4)
    a.do('edit f5',wait=.4); a.c('MoveCursor(3,8)'); a.do('HELLO',wait=W); a.do('','PF(3)',wait=W);a.do('show f5',wait=.4)
    a.do('delete f9',wait=.4); a.do('edit q',wait=.4); a.do('gamma',wait=W); a.do('','PF(3)',wait=.4); a.do('show q',wait=.4)
    h.p.terminate()
ts=[threading.Thread(target=go,args=(v,)) for v in '34']; [x.start() for x in ts]; [x.join() for x in ts]
