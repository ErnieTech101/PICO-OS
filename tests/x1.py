from t3 import *
v=sys.argv[1]; port=5700+int(v)
C=['/explain','/explain psw','/explain   PSW 000a0000 0000600d','/explain psw 020a0000800011CA','/explain psw 03890000 80020010','/explain psw 000A0000 00001234','/explain psw 12','/explain psw 000A0000 0000600G','/explain psw 000A0000 0000600D0','/explain pcr002','/explain PCR002E','/explain foo','/explain','/explain interrupt','/explain 10ad','/explain topics','/ipl 120','/devinit 000c x','/lisst','/list nothing','/help','/explain pcr999','/explain a b','/explain password','/explain psww','/crash']
rc='ipl 000c\npause 2\n/install\npause 1\ndevinit 000c messages.txt ascii\n/load pico1.messages.text\npause 2\ndevinit 000c topics.txt ascii\n/load pico1.topics.text\npause 2\nipl 120\npause 3\n/adduser dave\npause 1\n'+''.join(c+'\npause 1\n' for c in C)+'ipl 120\npause 3\n/halt\npause 1\nquit\n'
h=H('x1',v,rc,port,'m16.disk'); time.sleep(14); a=T(port,open(f't/x1{v}/a','w'))
for x in['dave','pass1','pass1','ipl 120','xyz','explain','explain topics','explain psw','','','explain locked']: a.do(x,wait=.7)
h.p.wait()
