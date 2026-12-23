import subprocess,os,shutil,sys,re
def mk(name,script,disk='blank',cfg=lambda c:c):
    for v in '34':
        k=f't/{name}{v}'; shutil.rmtree(k,ignore_errors=True); os.makedirs(k)
        shutil.copy('syscore.deck',k); open(k+'/milestone12.cnf','w').write(cfg(open('milestone12.cnf').read()))
        if disk=='blank': shutil.copy('system.disk',k)
        elif disk: shutil.copy(disk.replace('#',v),k+'/system.disk')
        open(k+'/r','w').write(script)
def start(name,v):
    k=f't/{name}{v}'
    if v=='3': return subprocess.Popen(['timeout','110','/usr/bin/hercules','-d','-f','milestone12.cnf'],cwd=k,env={**os.environ,'HERCULES_RC':'r'},stdin=subprocess.DEVNULL,stdout=open(k+'/o','w'),stderr=subprocess.STDOUT)
    return subprocess.Popen(['timeout','110','/opt/herc4/bin/hercules','-f','milestone12.cnf','-r','r','-o','o'],cwd=k,env={**os.environ,'LD_LIBRARY_PATH':'/opt/herc4/lib'},stdin=subprocess.DEVNULL,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
def show(name,vs='34'):
    for v in vs:
        print(f'===== {name} {v}')
        for l in open(f't/{name}{v}/o',errors='replace'):
            l=l.rstrip(); l=re.sub(r'^\d\d:\d\d:\d\d ','',l)
            if v=='4':
                if l.startswith('/') or ' wait state 0' in l or re.search(r'HHC\d+E|ipl ',l): print(l[:110])
            elif not re.match(r'HHC(PN|IN|HD|LG|TT|CP00[1-9]|CF|AO|DL)|/\(|Hercules|\(c\)|Built|Modes|Max|Using|Runn|\s+(tid|Without|With)|GR|hercules',l) and l: print(l[:110])
def sc(cmds): return ''.join(c+'\npause 1\n' for c in cmds)+'psw\nquit\n'
if __name__=='__main__':
    mk('main',sc(['ipl 000c','/help','/disk','/write 100 Hello from Dave','/read 100','/read 4095','/read 4096','/write 63 x','/write 64 y','/write 100','/write','/read x','/install','/halt','ipl 120','/read 100','/time','/install','/crash','ipl 120','/disk']))
    mk('nodisk',sc(['ipl 000c','/disk','/read 1','/install','/echo still fine']),None,lambda c:''.join(l for l in c.splitlines(1) if not l.startswith('0120')))
    ps=[start(n,v) for n in('main','nodisk') for v in '34']; [p.wait() for p in ps]
    show('main','3'); show('main','4'); show('nodisk')
