from t3 import *
v=sys.argv[1]; port=6100+int(v)+(20 if 'm18' in os.getcwd() else 0)
rc='ipl 000c\npause 2\n/install\npause 1\nipl 120\npause 3\n/adduser dave\npause 45\nquit\n'
h=H('ed',v,rc,port,'m18.disk'); a=T(port,open(f't/ed{v}/a','w'),model='3'); time.sleep(5)
W=.35
def k(x): a.c(x); time.sleep(W); a.show(x)
def cur(r,c): a.c(f'MoveCursor1({r},{c})')
for x in['dave','pass1','pass1','copy pico1.demo.job my.job','edit my.job']: a.do(x,wait=W)
def lc(r,s): cur(r,2); a.do(s,wait=W)
lc(4,'r3'); lc(5,'d'); lc(6,'c'); lc(9,'a'); lc(4,'i2'); a.do('new line one',wait=W); a.do('new line two',wait=W); k('Enter()')
cur(6,20); a.do('TYPED OVER',wait=W); lc(4,'cc'); lc(6,'cc'); lc(10,'b'); lc(5,'zz'); k('Reset()'); 
for p in('PF(8)','PF(7)','PF(12)','PF(1)','PF(3)','PF(11)','PF(10)'): k(p)
cur(30,4); a.do('save',wait=W); a.do('cancel',wait=W); a.do('show my.job',wait=W); a.do('edit my.job',wait=W); k('PF(3)'); a.do('list',wait=W)
h.p.terminate()
