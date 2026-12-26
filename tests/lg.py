from t3 import *
v,m=sys.argv[1:3]; port=5600+int(v)*10+int(m)
rc='ipl 000c\npause 2\n/install\npause 1\n/halt\npause 1\nipl 120\npause 3\n/adduser dave\npause 16\n/halt\npause 1\nquit\n'
h=H('lg'+m,v,rc,port,'m15.disk'); la=open(f't/lg{m}{v}/a','w'); time.sleep(1); 
if m=='4': a=T(port,la,model='4'); a.show('early'); time.sleep(8); a.show('after ipl')
else: time.sleep(9); a=T(port,la,model=m); a.show('connect')
for x in['nobody','x','dave','pass1','pass1','time','logoff','dave','wrong']: a.do(x,wait=.5)
h.p.wait()
