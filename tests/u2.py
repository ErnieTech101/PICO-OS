# Leaving in the middle, removed users, jobs, and one editor for two users
from t3 import *
v=sys.argv[1]; port=3500+int(v)*10
rc='ipl 000c\npause 2\n/adduser dave\npause 1\n/adduser bob\npause 1\n'
for f in('peek','poke','read'): rc+=f'devinit 000c {f}.job ascii\npause 1\n/load {f}.job\npause 1\n'
rc+='pause 42\n/users\npause 1\n/deluser bob\npause 5\n/adduser bob\npause 1\n/list\npause 1\n/log 30\npause 1\n/halt\npause 1\nquit\n'
h=H('u2',v,rc,port,'m13.disk'); t0=time.time()
def at(s): time.sleep(max(0,t0+s-time.time()))
at(13)
la=open(f't/u2{v}/a','w'); lb=open(f't/u2{v}/b','w')
a=T(port,la); b=T(port,lb)
for x in['dave','pass1','pass1']: a.do(x,wait=.6)
for x in['bob','pass2','pass2']: b.do(x,wait=.6)
a.do('submit peek'); a.do('submit poke'); a.do('submit read'); a.do('list')
# leaves in the middle of a MORE; someone else takes the seat
a.do('show pico1.messages.text')
a.c('Disconnect()'); time.sleep(1); a=T(port,la); a.show('A back: must be asked to log on')
b.do('time')
a.do('dave',wait=.6); a.do('pass1'); 
# the editor, interrupted
a.do('edit letter'); a.do('My private letter'); a.do('','Clear' if 0 else 'Enter')
a.c('Disconnect()'); time.sleep(1); a=T(port,la); a.show('back again')
b.do('edit'); b.do('edit mine')
a.do('dave',wait=.6); a.do('pass1'); a.do('edit'); a.do('','PF(3)'); a.do('show letter')
b.do('edit pico1.edit.text'); b.do('HACK'); b.do('','PF(3)'); b.do('','PF(12)'); b.do('cancel')
b.do('time'); print(time.time()-t0)
at(68); b.show('bob removed'); b.do('bob'); b.do('pass2')
h.p.wait()
