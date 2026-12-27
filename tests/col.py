from t3 import *
import re
v,m=sys.argv[1:3]; port=5800+int(v)*10+int(m)
rc='ipl 000c\npause 2\n/install\npause 1\ndevinit 000c edithelp.txt ascii\n/load pico1.edit.text\npause 1\nipl 120\npause 3\n/adduser dave\npause 40\n/halt\npause 1\nquit\n'
h=H('col'+m,v,rc,port,'m18.disk'); la=open(f't/col{m}{v}/a','w'); time.sleep(9); a=T(port,la,('-model',f'327{sys.argv[3]}-{m}') if len(sys.argv)>3 else (),model=m)
FF={}
def look(why):
    a.show(why); o,_=a.c('ReadBuffer(Ascii)'); n={}
    for l in o:
        cur=None
        for tok in l.split():
            if tok.startswith('SF('):
                at=dict(x.split('=') for x in tok[3:-1].split(',')); cur=(at.get('c0'),at.get('42','none')); n[cur]=n.get(cur,0)+1
    print(v,m,why,n)
look('logon'); 
for x in['dave','pass1','pass1','help']: a.do(x,wait=.5)
look('help')
for x in['','time','edit new.text']: a.do(x,wait=.5)
look('edit'); a.do('hello there',wait=.5); look('edit2'); a.c('Home()'); a.do('i5',wait=.5)
a.c('PF(1)'); time.sleep(.5); look('edhelp'); a.c('PF(3)'); time.sleep(.5); a.do('save',wait=.5); a.c('PF(3)');time.sleep(.5); a.do('list',wait=.5); a.do('show new.text',wait=.5); look('end')
h.p.terminate()
