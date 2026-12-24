# Milestone 14: logging on, on an upgraded milestone 13 disk
from t3 import *
v=sys.argv[1]; md=sys.argv[2] if len(sys.argv)>2 else '4'
port=3400+int(v)*10+int(md)
cmds=['ipl 000c','/install','/halt','ipl 120','devinit 000c messages.txt ascii','/load pico1.messages.text']
rc=''.join(c+'\n'+f'pause {2 if "load" in c or "ipl" in c or "inst" in c else 1}\n' for c in cmds)
# console commands arrive while the terminals work, at fixed times
rc+='pause 6\n/adduser dave\npause 1\n/adduser bob\npause 1\n/adduser pico1\npause 1\n/adduser dave\npause 1\n/adduser\npause 1\n/users\npause 40\n/users\npause 1\n/show pico1.users\npause 1\n/delete pico1.users\npause 1\n/list\npause 1\n/deluser bob\npause 6\n/log 80\npause 1\n/password\npause 1\n/halt\npause 1\nquit\n'
h=H('u1',v,rc,port,'m13.disk'); t0=time.time()
def at(s): time.sleep(max(0,t0+s-time.time()))
time.sleep(9)
a=T(port,open(f't/u1{v}/a','w'),model=md); b=T(port,open(f't/u1{v}/b','w'),model=md)
a.show('first'); b.show('first')
a.do('list'); a.do('','PF(1)')
at(27)
a.do('halt'); a.do('zz'); a.do('dave'); a.do('dave')
for x in ['abc','Secret1','Secret2','Secret1','Secret1']: a.do(x)
b.do('logon bob'); b.do('bobpw'); b.do('bobpw')
a.do('list'); a.do('help'); a.do('halt'); a.do('mem 1000'); a.do('show pico1.log'); a.do('show pico1.users')
a.do('delete pico1.hello.prog'); a.do('save pico1.x'); a.do('save bob.x'); a.do('run hello'); a.do('user'); a.do('user bob')
a.do('save secret'); a.do('my text'); a.do('','PF(3)')
b.do('list'); b.do('show dave.secret.text'); b.do('delete dave.secret.text'); b.do('show dave.none.text'); b.do('edit dave.secret.text'); b.do('print dave.secret.text')
b.do('password'); b.do('bobpw'); b.do('newpw'); b.do('newpw'); b.do('logoff'); b.do('bob'); b.do('bobpw'); b.do('bob'); b.do('newpw')
b.do('password'); b.do('','PF(3)'); b.do('time'); b.do('','PF(12)')
print(time.time()-t0)
h.p.wait(); a.show('end'); b.show('end')
