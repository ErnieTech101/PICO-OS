# jobs at a 3270: EXPLAIN, the operator, a terminal that leaves
from t3 import *
v=sys.argv[1]; port=5500+int(v)
rc='ipl 000c\npause 2\n/install\npause 1\n/halt\npause 1\nipl 120\npause 3\n/adduser dave\npause 1\n'
for j in('diary','hack','stop'): rc+=f'devinit 000c {j}.job ascii\npause 1\n/load {j}.job\npause 1\n'
rc+='pause 24\next\npause 14\n/log 40\npause 1\n/halt\npause 1\nquit\n'
h=H('u3',v,rc,port,'m14.disk'); t0=time.time(); time.sleep(16)
la=open(f't/u3{v}/a','w'); a=T(port,la)
for x in['dave','pass1','pass1','submit diary explain','','submit diary','submit hack explain','','submit hack check']: a.do(x,wait=.7)
a.do('submit stop'); a.do('50'); time.sleep(max(0,t0+45-time.time())); a.show('after ext')
a.do('submit stop'); a.c('Disconnect()'); time.sleep(1); a=T(port,la); a.show('back'); a.do('dave'); a.do('pass1'); a.do('list')
h.p.wait()
