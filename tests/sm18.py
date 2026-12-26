# sm18.py version: the zip, as START-HERE says: pico-os.sh in a real terminal
import subprocess,sys,os,shutil,time,t3
v=sys.argv[1]; k=f't/z{v}'; shutil.rmtree(k,ignore_errors=True); shutil.copytree('z',k); port=5200+int(v)
c=open(k+'/hercules.cnf').read(); open(k+'/hercules.cnf','w').write(f'CNSLPORT {port}\n'+c)
e={**os.environ,'PATH':f'/tmp/h{v}:'+os.environ['PATH'],'TZ':'America/New_York','KEYS':'/adduser anna\\r'}
s=open('/tmp/pt/pt.py').read().replace('end-7','end-t+7'); open('/tmp/pt/pt2.py','w').write(s)
p=subprocess.Popen(['python3','/tmp/pt/pt2.py',k,'34','sh','pico-os.sh'],env=e,stdout=open(k+'/out','w'))
time.sleep(10); a=t3.T(port,open(f't/z{v}.txt','w'),model='4')
for x in['anna','tiger','tiger','explain topics','list','rexx hello','submit diary explain','submit demo','submit paper','submit nosuch','explain','explain start','time','explain psw 020A0000 800011DE']: a.do(x,wait=.7)
p.wait()
