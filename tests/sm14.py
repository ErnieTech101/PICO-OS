# the zip, as the README says
import subprocess,sys,os,shutil,time
import t3
v=sys.argv[1]; k=f't/z{v}'; shutil.rmtree(k,ignore_errors=True); shutil.copytree('z',k); port=5200+int(v)
c=open(k+'/milestone14.cnf').read(); assert 'CNSLPORT  3270' in c
open(k+'/milestone14.cnf','w').write(c.replace('CNSLPORT  3270',f'CNSLPORT  {port}'))
open(k+'/r','w').write('ipl 120\npause 3\n/adduser anna\npause 25\n/users\npause 1\n/halt\npause 1\nquit\n')
h=['timeout','60']+(['/usr/bin/hercules','-d','-f','milestone14.cnf'] if v=='3' else ['/opt/herc4/bin/hercules','-f','milestone14.cnf','-r','r','-o','o'])
p=subprocess.Popen(h,cwd=k,env={**os.environ,'HERCULES_RC':'r','LD_LIBRARY_PATH':'/opt/herc4/lib' if v=='4' else ''},stdin=subprocess.DEVNULL,stdout=open(k+('/o' if v=='3' else '/o2'),'w'),stderr=subprocess.STDOUT)
time.sleep(7); a=t3.T(port,open(f't/z{v}.txt','w'),model='4')
for x in['anna','tiger','tiger','list','run hello','explain pus016','edit hi','PICO','','END','show hi','print hi','submit dave.demo.job']: a.do(x,wait=.8)
p.wait()
