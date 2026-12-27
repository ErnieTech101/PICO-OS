from t3 import *
v=sys.argv[1]; port=7300+int(v)
rc='ipl 000c\npause 2\n/install\npause 1\n/adduser anna\npause 1\n/adduser all\npause 1\n/adduser dave\npause 1\n/send all \'Hello there\'\npause 22\n/send all \'PICO/OS stops at five\'\npause 1\n/send dave hi\npause 1\n/listds pico1.core\npause 1\n/listds pico1.log\npause 1\n/listds pico1.users\npause 1\n/listds dave.notes.text\npause 1\n/users\npause 9\n/deluser anna\npause 1\n/listds dave.notes.text\npause 1\n/adduser bob\npause 1\n/listds dave.notes.text\npause 1\n/help\npause 1\n/help mem\npause 20\nquit\n'
h=H('sd',v,rc,port,'m21t.disk'); time.sleep(10); W=.2
a=T(port,open(f't/sd{v}/a','w'),model='3'); b=T(port,open(f't/sd{v}/b','w'),model='3')
def A(*l):
    for x in l: a.do(x,wait=W)
def B(*l):
    for x in l: b.do(x,wait=W)
A('dave','pass1','pass1','save notes','first line','second line','.','send anna hey')
B('anna','pass2','pass2')
b.c('String("show pi")'); time.sleep(.2); b.show('b half typed')
A("send anna 'Lunch?'"); b.show('b half typed + message'); B('co1.hello.rexx'); b.show('after enter')
A('send anna','send','send all bye','send operator paper please','send dave me','send eve x','send anna '+'y'*63,'send anna '+'z'*64,"send anna 'it''s'")
b.show('b after'); 
B('show dave.notes.text','list dave'); A('permit notes anna'); B('show dave.notes.text','list dave','listds dave.notes.text','edit dave.notes.text'); b.show('edit'); b.c('PF(3)'); time.sleep(.3); b.show('pf3')
B('copy dave.notes.text mine','append mine dave.notes.text','delete dave.notes.text','rename dave.notes.text x','permit dave.notes.text anna read','listds mine')
a.show('a')
for x in range(60):
    if 'stops at five' in str(b.show('w')): break
    time.sleep(.4)
A('listds notes','permit notes anna none','listds notes'); B('show dave.notes.text'); A('permit notes anna read','permit notes dave','permit notes eve','permit nosuch anna','permit pico1.demo.job anna','permit notes anna write','permit notes','permit','permit notes anna read x','listds pico1.demo.job','listds pico1.hello.prog','listds pico1.log','listds','listds nosuch','rename notes diary','listds diary','rename diary notes','help send','explain permit','explain listds','help nosuch','help')
a.show('end'); b.show('end'); time.sleep(14)
b.do('bob',wait=W); B('pass3','pass3','show dave.notes.text'); A('listds notes'); 
h.p.wait(40)
