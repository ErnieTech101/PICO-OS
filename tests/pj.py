from t3 import *
v=sys.argv[1]; port=7400+int(v)
h=H('pj',v,'ipl 120\npause 2\n/adduser dave\npause 1\n/adduser anna\npause 34\nquit\n',port,'m21.disk'); time.sleep(5); W=.35
a=T(port,open(f't/pj{v}/a','w'),model='3'); b=T(port,open(f't/pj{v}/b','w'),model='3')
def A(*l):
    for x in l: a.do(x,wait=W)
def B(*l):
    for x in l: b.do(x,wait=W)
A('dave','pass1','pass1','save notes','b line','a line','.','save hi.rexx',"say 'hi from dave'",'.','save read.job','//READ JOB','//S1 EXEC PGM=SORT','//SYSIN DD DSN=DAVE.NOTES.TEXT','//SYSOUT DD SYSOUT=*','//S2 EXEC PGM=SORT','//SYSIN DD DSN=DAVE.NOTES.TEXT','//SYSOUT DD DSN=DAVE.NOTES.TEXT','.','show pico1.diary.job')
B('anna','pass2','pass2','submit dave.read.job'); A('permit read.job anna','permit hi.rexx anna'); B('submit dave.read.job','rexx dave.hi.rexx'); A('permit notes anna'); B('submit dave.read.job','edit dave.notes.text')
b.c('String("x")'); b.c('PF(3)'); time.sleep(.4); b.show('pf3'); b.c('PF(12)'); time.sleep(.3); b.do('cancel',wait=W)
A('delete notes','save notes','new','.'); B('show dave.notes.text','send all from anna'); A('save s.rexx',"'SEND ANNA from REXX'",'.','rexx s'); a.show('A end'); b.show('B end')
h.p.wait(40)
