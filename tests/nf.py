from t3 import *
v=sys.argv[1]; m=sys.argv[2] if len(sys.argv)>2 else '3'; port=6500+int(v)*10+int(m)
rc='ipl 000c\npause 2\n/install\npause 1\n/halt\npause 1\nipl 120\npause 3\n/adduser dave\npause 1\n/adduser eve\npause 1\n/sysstat\npause 1\n/sysstat ucb\npause 1\n/profile\npause 1\n/users\npause 1\n/rename pico1.demo.job pico1.demo2.job\npause 1\n/rename pico1.core x\npause 1\n/rename pico1.log pico1.logg\npause 1\n/rename pico1.users a.b.c\npause 45\nquit\n'
h=H('nf',v,rc,port,'m19.disk'); time.sleep(11); a=T(port,open(f't/nf{v}/a','w'),model=m); W=.45
a.show('logo')
for x in['dave','pass1','pass1','profile','sysstat','sysstat devices']: a.do(x,wait=W)
a.do('sysstat storage',wait=W); a.do('',wait=W) if m=='2' else 0
for x in['save my.job','hello','.','rename my.job your','rename your.job mine.text','rename mine nosuch.prog','rename pico1.demo2.job x','rename mine pico1.y','rename mine eve.a.text','rename nosuch a','rename mine','rename','rename mine a b','rename mine mine','rename mine abcdefghijk','rename mine h.prog','save other','one','two','.','rename mine other','rename mine lower.case.note','list','profile','sysstat bogus','sysstat   storage','submit x','explain']: a.do(x,wait=W)
a.do('logoff',wait=W); a.do('dave',wait=W); a.do('pass1',wait=W); a.do('profile',wait=W)
h.p.terminate()
