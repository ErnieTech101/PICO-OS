# pt.py dir seconds cmd... : run in a real terminal; print the text that went by
import pty,os,sys,time,select,struct,fcntl,termios,re,signal
d,t=sys.argv[1],float(sys.argv[2]); keys=os.environ.get('KEYS','')
pid,fd=pty.fork()
if pid==0:
    fcntl.ioctl(0,termios.TIOCSWINSZ,struct.pack('HHHH',50,130,0,0)); os.chdir(d); os.environ['TERM']='xterm'; os.execvp(sys.argv[3],sys.argv[3:])
fcntl.ioctl(fd,termios.TIOCSWINSZ,struct.pack('HHHH',50,130,0,0))
end=time.time()+t; b=b''; sent=False
while time.time()<end:
    if keys and not sent and time.time()>end-7: os.write(fd,keys.encode().decode('unicode_escape').encode()); sent=True
    if select.select([fd],[],[],.3)[0]:
        try: x=os.read(fd,65536)
        except OSError: break
        if not x: break
        b+=x
try: os.kill(pid,signal.SIGTERM)
except OSError: pass
s=re.sub(r'\x1b\[[0-9;?]*[A-Za-z]','\n',b.decode('latin1')); seen=[]
for l in s.split('\n'):
    l=l.strip('\r \x07')
    if len(l)>3 and l not in seen[-60:]: seen.append(l)
print('\n'.join(seen))
