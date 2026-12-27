from t3 import *
v=sys.argv[1]; port=7100+int(v)+10*int(sys.argv[2])
rc='ipl 000c\npause 2\n/install\npause 1\n/adduser dave\npause 1\n/copy pico1.log a.log\npause 1\n/copy pico1.core x\npause 1\n/rename pico1.log z\npause 1\n/append pico1.edit.text pico1.log\npause 30\nquit\n'
h=H('xp',v,rc,port,'up.disk'); time.sleep(9); a=T(port,open(f't/xp{v}/a','w'),model='3'); W=.25
P=1
for x in ['dave','pass1','pass1']+['help','explain append','explain concat','explain copy','explain list','explain pds043','explain pds044','explain pds045','explain pds046','explain pds047','explain pds048','list pico1','sysstat storage']: a.do(x,wait=W)
h.p.terminate()
