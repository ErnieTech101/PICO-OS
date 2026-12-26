from t8 import *
import sys
G=sys.argv[1:] or ['up9','x','w','up','j','k','e','b','n','f','d']
_go=go
def go(n,*a):
    if n in G: _go(n,*a)
MSG=['devinit 000c messages.txt ascii',('/load pico1.messages.text',5),'devinit 000c topics.txt ascii',('/load pico1.topics.text',4)]
HLP=['devinit 000c edithelp.txt ascii','/load pico1.edit.text']
go('up',['ipl 000c','/list','/install','/halt','ipl 120','/list','/run hello','/show notes','/run guess','/.'],'m8.disk')
J=lambda f:[f'devinit 000c {f} ascii','/submit']
go('j',['ipl 000c','/format yes','/install','/halt','ipl 120']+L('copy','pico1.copy.prog')+L('sort','pico1.sort.prog')+L('hello')+L('oops')+L('t_dd','tdd')+['devinit 000c demo.job ascii','/load demo.job','/list','/show demo.job',('/submit demo',3)]+[('/list',2),'/show people']+J('win.job')+J('bad.job')+['/disk'])
go('k',['ipl 000c','/format yes']+L('copy','pico1.copy.prog')+L('hello')+L('oops')+L('t_dd','tdd')+J('dd.job')+J('dd2.job')+['/list']+J('none.job')+J('fail.job')+['/submit nope','/submit','/submit a..b','/user','/user bob','/run hello','/run dave.hello.prog','/user dave','/save x.prog','/save loop.job','///L JOB','/A EXEC PGM=OOPS,PARM=LOOP','/B EXEC PGM=HELLO','/.',('/submit loop',2),'ext','/echo ok','/mem 1000 20','/delete hello','/delete hello.prog','/run hello','/show a.b.c.d.toolongname','/user a.b'])
S=['ipl 000c','/format yes']+L('copy','pico1.copy.prog')+L('sort','pico1.sort.prog')+L('hello')+L('t_dd','tdd')
go('e',['ipl 000c','/format','/format no','/format yes']+[x for i in range(1,17) for x in J(f'e{i}.job')])
go('b',S+J('big.job')+J('big1.job')+J('emp.job')+['/list','/run copy','/user abcdefgh','/user','/halt','ipl 000c','/user']+L('t_br14','t-br14')+L('t_priv','t-priv')+['/run t-br14','/run t-priv'])
go('n',['ipl 000c','/list','/submit','/user','/help'],None)
go('f',['ipl 000c','/list','/save x','/x','/.','/delete f001.text','/save x','/x','/.','/submit','/halt'],'full.disk')
go('d',S+['/disk']+J('dd2.job')+J('dd3.job')+['/list'],'small.disk')
go('r',S+L('t_br14','t-br14')+L('t_priv','t-priv')+['/run t-br14','/run t-priv','/user carol','/install','/halt','ipl 120','/user','/run hello','/disk','/write 100 Hello','/read 100','/write 71 x','/write 72 y','/write 300 Hi there','/read 300','/read 4096','/time','/wait 1','/mem 2000000','/echo hi','/format yes','/user','/install','/halt'])
go('r2',['ipl 000c','/crash'])
go('mk',['ipl 000c','/format yes','/install']+MSG+HLP+L('copy','pico1.copy.prog')+L('sort','pico1.sort.prog')+L('hello','pico1.hello.prog')+L('guess','pico1.guess.prog')+L('rexx','pico1.rexx.prog')+[x for n in('hello','primes','letter') for x in(f'devinit 000c {n}.rexx ascii',f'/load pico1.{n}.rexx')]+['devinit 000c demo.job ascii','/load pico1.demo.job','devinit 000c paper.job ascii','/load pico1.paper.job','devinit 000c diary.job ascii','/load pico1.diary.job','/delete pico1.log','/list','/halt'])
go('up9',['ipl 000c','/list','/install','/list','/halt','ipl 120','/list','/run copy','/submit demo']+MSG+['/explain','/log','/halt','ipl 120','/log 5'],'m9.disk')
go('x',['ipl 000c','/explain','/format yes']+['/explain pds010']+MSG+['/explain pds010e','/explain PJL036','/explain','/xyz','/explain','/explain zzz999','/explain ab','/delete pico1.core','/install','/delete pico1.core','/save pico1.core','/a','/.','/show pico1.core','/show pico1.log','/list','/delete pico1.log','/list','/time','/list','/log 3','/user bob','/show pico1.log','/run hello','/crash'])
go('w',['ipl 000c','/list','/time','/list','/show pico1.log','/halt'],'big.disk')
if __name__=='__main__':

    import glob
    for g in G:
        for v in '34':
            for f in glob.glob('*.job')+['hello.rexx','primes.rexx','letter.rexx','topics.txt']+['messages.txt','edithelp.txt']: shutil.copy(f,f't/{g}{v}')
    # the 3.13 copies all at once, then the 4.x ones two at a time
    ps=[start(g,'3') for g in G]; [p.wait() for p in ps]
    from concurrent.futures import ThreadPoolExecutor as X
    with X(3) as x: list(x.map(lambda g:start(g,'4').wait(),G))
