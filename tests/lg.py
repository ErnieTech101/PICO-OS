from t3 import *
v,m=sys.argv[1:3]; port=5600+int(v)*10+int(m)
rc='ipl 000c\npause 2\n/install\npause 1\n/halt\npause 1\nipl 120\npause 3\n/adduser dave\npause 27\n/deluser dave\npause 2\n/halt\npause 2\nquit\n'
h=H('lg'+m,v,rc,port,'m16.disk'); la=open(f't/lg{m}{v}/a','w'); time.sleep(1)
if m=='4': a=T(port,la,model='4'); a.show('early'); time.sleep(8); a.show('after ipl')
else: time.sleep(9); a=T(port,la,model=m); a.show('connect')
W=.6
for x in['nobody','xxxx','dave','ab','pass1','pass2','pass1','pass1','time']: a.do(x,wait=W)
a.do('','PF(12)'.replace('(12)','') and 'Enter',wait=W)
a.do('password',wait=W); a.do('pass1',wait=W); a.do('pass3',wait=W); a.do('pass3',wait=W)
a.do('logoff',wait=W); a.do('dave',wait=W); a.c('PF(3)'); time.sleep(W); a.show('PF3'); a.do('dave',wait=W); a.do('wrong',wait=W); a.do('','Clear',wait=W); a.do('dave',wait=W); a.do('',wait=W); a.do('pass3',wait=W); a.do('list',wait=W)
time.sleep(max(0,1)); h.p.wait(); a.show('end')
