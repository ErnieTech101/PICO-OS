import re,subprocess,os,shutil,sys
v=sys.argv[1]; k=f't/y{v}'; shutil.rmtree(k,ignore_errors=True); shutil.copytree('z',k); shutil.copy('m16.disk',k+'/system.disk')
c=open(k+'/milestone17.cnf').read(); open(k+'/milestone17.cnf','w').write(c.replace('CNSLPORT  3270',f'CNSLPORT  527{v}'))
r=open('z/README.txt').read(); i=r.index('ipl 00c'); j=r.index('Your files, users',i)
L=[l.strip() for l in r[i:j].split('\n') if re.match(r'\s+(ipl|/|devinit)',l) or 'ipl 00c' in l]; print(L)
open(k+'/r','w').write(''.join(f'{l}\npause {3 if "ipl" in l else 1}\n' for l in L+['/list','/rexx hello','/rexx primes 3','/explain prx022','/explain ebcdic','/explain psw 000a0000 00000bad','/ipl 120','/halt'])+'quit\n')
h=['timeout','60']+(['/usr/bin/hercules','-d','-f','milestone17.cnf'] if v=='3' else ['/opt/herc4/bin/hercules','-f','milestone17.cnf','-r','r','-o','o'])
subprocess.run(h,cwd=k,env={**os.environ,'HERCULES_RC':'r','LD_LIBRARY_PATH':'/opt/herc4/lib' if v=='4' else ''},stdin=subprocess.DEVNULL,stdout=open(k+('/o' if v=='3' else '/o2'),'w'),stderr=subprocess.STDOUT)
