from t3 import *
v=sys.argv[1]; port=6700+int(v)
rc='ipl 000c\npause 2\n/install\npause 1\n/adduser dave\npause 9\n/time\npause 8\n/echo CONSOLE\npause 20\nquit\n'
h=H('wt',v,rc,port,'m19.disk'); time.sleep(5); a=T(port,open(f't/wt{v}/a','w'),model='3'); W=.5
for x in['dave','pass1','pass1','save x']: a.do(x,wait=W)
time.sleep(5)
for x in['line one','line two','.','show x','edit x']: a.do(x,wait=W)
time.sleep(5)
a.do('top line',wait=W); a.c('PF(3)'); time.sleep(W); a.do('show x',wait=W)
h.p.terminate()
