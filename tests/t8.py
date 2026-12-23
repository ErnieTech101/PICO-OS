from run import *
import glob
def go(name,cmds,disk='blank.disk',first=5):
    mk(name,'',disk)
    for v in '34':
        k=f't/{name}{v}'
        for f in glob.glob('*.deck'): shutil.copy(f,k)
        out=''
        for c in cmds:
            p=1
            if isinstance(c,tuple): c,p=c
            out+=c+f'\npause {first if c.startswith('ipl') else p}\n'
        open(k+'/r','w').write(out+'psw\nquit\n')
L=lambda p,n=None:[f'devinit 000c {p}.deck ebcdic',f'/load {n or p}']
A=['ipl 000c','/format yes','/install']+L('hello')+L('guess')+L('oops')+['/load again','/list','/halt','ipl 120','/run hello','/run hello Dave   was here','/run oops','/run oops loop','ext','/time','/show hello','/run guess','/abc','/50','/101','/','/.','/run nothere','/run','/save txt','/x','/.','/run txt','/list']
B=['ipl 000c','/format yes']+L('t_br14')+L('t_priv')+L('t_svc9')+L('t_area')+L('t_edge')+L('t_jump')+['devinit 000c syscore.deck ebcdic','/load bad','ext','/run t_br14','/run t_priv','/run t_svc9','/run t_area','/run t_edge','/run t_jump','/echo hi','ext','/wait 1','/run t_br14','/mem 1000 10','/crash']
if __name__=='__main__':
    go('a',A); go('b',B)
    for g in ('a','b'):
        ps=[start(g,v) for v in '34']; [p.wait() for p in ps]
