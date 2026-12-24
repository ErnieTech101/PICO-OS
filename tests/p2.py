from t3 import *
import threading
sub=lambda f,w=2:f'devinit 000c {f} ascii\npause 1\n/submit\npause {w}\n'
RC={
'a':'/load t-big.prog\npause 1\n'.join(['devinit 000c t_big.deck ebcdic\npause 1\n',''])+sub('big.txt',12)+sub('two.txt'),
'b':'detach 000e\npause 1\n/print demo.job\npause 1\n'+sub('two.txt')+'attach 000e 1403 new.txt crlf\npause 1\n/print demo.job\npause 1\n'+sub('two.txt')+'devinit 000e nodir/x.txt crlf\npause 1\n/print demo.job\npause 1\n'+sub('two.txt')+'devinit 000e printer.txt crlf noclear\npause 1\n/print demo.job\npause 1\n',
}
def go(n,v):
    port=5000+int(time.time())%4000+int(v)*10+ord(n)
    h=H(n,v,'pause 1\nipl 000c\npause 2\n'+RC[n]+'/halt\npause 1\nquit\n',port,disk='m12.disk')
    for f in('big.txt','two.txt'): shutil.copy(f,h.k)
    h.p.wait(90)
ts=[threading.Thread(target=go,args=(n,v)) for v in '34' for n in 'ab']; [x.start() for x in ts]; [x.join() for x in ts]
