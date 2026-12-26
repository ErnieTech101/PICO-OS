import atexit,subprocess,os,shutil,time,sys,glob
class H:
    def __init__(s,name,v,rc,port,disk='m11.disk'):
        s.k=k=f't/{name}{v}'; shutil.rmtree(k,ignore_errors=True); os.makedirs(k); s.port=port
        for f in glob.glob('*.deck')+glob.glob('*.job')+glob.glob('*.rexx')+['topics.txt','messages.txt','edithelp.txt']: shutil.copy(f,k)
        shutil.copy(disk,k+'/system.disk'); open(k+'/milestone17.cnf','w').write(open('milestone17.cnf').read().replace('CNSLPORT  3270',f'CNSLPORT  {port}'))
        open(k+'/r','w').write(rc)
        if v=='3': s.p=subprocess.Popen(['timeout','150','/usr/bin/hercules','-d','-f','milestone17.cnf'],cwd=k,env={**os.environ,'HERCULES_RC':'r'},stdin=subprocess.DEVNULL,stdout=open(k+'/o','w'),stderr=subprocess.STDOUT)
        else: s.p=subprocess.Popen(['timeout','150','/opt/herc4/bin/hercules','-f','milestone17.cnf','-r','r','-o','o'],cwd=k,env={**os.environ,'LD_LIBRARY_PATH':'/opt/herc4/lib'},stdin=subprocess.DEVNULL,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
        atexit.register(s.p.terminate)
class T:
    def __init__(s,port,log,opts=(),model='2'):
        s.log=log
        s.p=subprocess.Popen(['s3270','-model',model,*opts],stdin=subprocess.PIPE,stdout=subprocess.PIPE,text=True,errors='replace')
        s.c('Set(aidWait,false)')
        for i in range(30):
            if s.c(f'Connect(localhost:{port})')[1]: break
            time.sleep(.5)
        s.c('Wait(3,Output)'); s.c('Wait(5,InputField)'); time.sleep(.3)
    def c(s,x):
        s.p.stdin.write(x+'\n'); s.p.stdin.flush(); o=[]
        while 1:
            l=s.p.stdout.readline().rstrip('\n')
            if l in('ok','error',''): return o,l=='ok'
            o.append(l[6:] if l.startswith('data: ') else l)
    def show(s,why=''):
        o,_=s.c('Ascii()'); s.log.write(f'---- {why}\n'+'\n'.join(x.rstrip() for x in o)+'\n'); s.log.flush(); return '\n'.join(o)
    def do(s,text,key='Enter',wait=1.0,show=True):
        if text: s.c('String("%s")'%text.replace('\\','\\\\').replace('"','\\"'))
        st=s.c('Query(Cursor)'); r=s.c(key+'()'); time.sleep(wait)
        return s.show(f'{text!r} {key}') if show else None
