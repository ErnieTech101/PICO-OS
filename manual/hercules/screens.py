"""Run Hercules 4.x and PICO/OS, and keep the real screens in shots.json.

Usage: python3 manual/hercules/screens.py HERCULES RUN
HERCULES is the program, RUN the run folder of a PICO/OS
release. The screens in the guide are from Version 1.0. Needs Linux,
root (each machine gets a network of its own) and pip install pyte.
"""
import fcntl, json, multiprocessing as mp, os, pty, re, select, shutil, struct, sys, tempfile, termios, time
import pyte
HERC, RUN = map(os.path.abspath, sys.argv[1:3]); WORK = tempfile.mkdtemp()
class Machine:
    def __init__(s, name, damage=None, files={}):
        d = f'{WORK}/{name}'; shutil.copytree(RUN, d); os.mkdir(d+'/printer'); w = d+'/system/'
        shutil.copy(w+'fresh.disk', w+'system.disk')
        for f, t in files.items(): open(w+f, 'w').write(t)
        if damage:
            with open(w+'system.disk', 'r+b') as f: f.write(bytes(damage))
        s.sc = pyte.Screen(100, 150); s.st = pyte.ByteStream(s.sc)
        pid, s.fd = pty.fork()
        if not pid:
            os.chdir(w); os.environ.update(HERCULES_RC='hercules.rc', TERM='xterm', PICOTZ='-0500')
            os.execvp('unshare', ['unshare', '-n', 'sh', '-c', f'ip link set lo up; exec {HERC} -f hercules.cnf'])
        fcntl.ioctl(s.fd, termios.TIOCSWINSZ, struct.pack('HHHH', 150, 100, 0, 0)); s.wait(6)
    def wait(s, t):
        e = time.time()+t
        while time.time() < e:
            if select.select([s.fd], [], [], .1)[0]: s.st.feed(os.read(s.fd, 65536))
    def type(s, x, w=1.5): os.write(s.fd, x.encode()+b'\r'); s.wait(w)
    def key(s, x, w=2): os.write(s.fd, x); s.wait(w)
    def shot(s, first=None, last=None, bottom=False):
        """From the last line that has `first` in it, without the lines for Hercules's makers"""
        a = [x.rstrip() for x in s.sc.display]; a[0] = a[0].rstrip('+').rstrip(); b = [x for x in a[:-2] if x]
        if first: b = b[max(i for i, x in enumerate(b) if first in x):]
        if last: b = b[:max(i for i, x in enumerate(b) if last in x)+1]
        b = [x for x in b if not re.match('HHC00(007|100)I', x)]
        return '\n'.join(b + (a[-2:] if bottom else []))
def one(_):
    h = Machine('one', files={'notes.txt': 'Milk\r\nBread\r\nTea\r\n', 'loop.rexx': 'DO FOREVER\nx = 1\nEND\n'}); o = {}
    o['start'] = h.shot('ARCHLVL', bottom=True)
    h.type('list'); h.type('/time'); o['slash'] = h.shot('HHC01603I list')
    h.type('devlist'); o['devlist'] = h.shot('HHC01603I devlist')
    h.key(b'\x1b'); p = [x.rstrip() for x in h.sc.display]; o['panel'] = '\n'.join(p[:24]); h.key(b'\x1b')
    h.type('devinit 000c notes.txt ascii'); h.type('/load guest.notes.text', 2); h.type('/show guest.notes.text'); o['cards'] = h.shot('HHC01603I devinit')
    h.type('devinit 000c loop.rexx ascii'); h.type('/load guest.loop.rexx', 2); h.type('/user guest'); h.type('/rexx loop', 2); h.type('/time', 2)
    busy = h.shot('"rexx loop"', bottom=True); assert 'mips 0.0' not in busy, busy
    h.type('ext', 2); o['loop'] = h.shot('"rexx loop"') ; o['busy'] = busy.split('\n')[-1]
    h.type('/halt', 2); o['halt'] = h.shot('"halt"')
    h.type('ipl 120', 4); assert 'PCN002I' in h.shot('HHC01603I ipl 120')
    return o
def rescue(_):
    h = Machine('rescue', damage=28672); a = h.shot('HHC01603I ipl 120')
    for x, w in (('devinit 000c syscore.deck ebcdic', 1), ('ipl 00c', 4), ('/install', 3), ('/halt', 2), ('ipl 120', 4)): h.type(x, w)
    o = a + '\n' + h.shot('HHC01603I devinit'); h.type('/list'); assert 'PICO1.DIARY.JOB' in h.shot('"list"')
    return {'rescue': '\n'.join(x for x in o.split('\n') if 'Script 1' not in x)}
if __name__ == '__main__':
    with mp.Pool(2) as p: r = [p.apply_async(f, (0,)) for f in (one, rescue)]; out = {k: v for x in r for k, v in x.get().items()}
    json.dump(out, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'shots.json'), 'w'), indent=1)
