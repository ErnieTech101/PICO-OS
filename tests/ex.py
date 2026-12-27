from t3 import *
v=sys.argv[1]; port=6300+int(v)
rc='ipl 000c\npause 2\n/install\npause 1\nipl 120\npause 12\n/adduser dave\npause 1\n/adduser eve\npause 12\n/explain\npause 1\n/lisst\npause 1\n/explain\npause 12\nquit\n'
h=H('ex',v,rc,port,'m19.disk'); time.sleep(8); a=T(port,open(f't/ex{v}/a','w'),model='3'); b=T(port,open(f't/ex{v}/b','w'),model='3')
W=.5
a.do('dave',wait=W); time.sleep(7)
for x in['dave','pass1','pass1','explain']: a.do(x,wait=W)
a.c('PF(3)'); time.sleep(W); a.c('PF(4)'); time.sleep(W); a.do('show nosuch',wait=W)
for x in['eve','xx','pass2','pass2','bogus']: b.do(x,wait=W)
a.do('explain',wait=W); b.do('explain',wait=W); time.sleep(10); a.do('explain',wait=W); a.do('logoff',wait=W); a.do('eve',wait=W); a.do('pass2',wait=W); a.do('explain',wait=W)
h.p.terminate()
