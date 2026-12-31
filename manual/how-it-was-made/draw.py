"""Line drawings for "How PICO/OS Was Made": black on white, like old IBM manuals. svg(name) gives one.
The drawings of the disk are made from a real disk: run/system/fresh.disk in the pico-os repo."""
import re
from pathlib import Path
from disk import disk,runs
REPO=Path(__file__).resolve().parents[2]; IM=REPO/'docs/images'; D=disk(REPO/'run/system/fresh.disk'); FILES=D['files']; OF={}
for f in FILES:
    if f['kind']!='core':
        for b in range(f['start'],f['start']+f['blocks']): OF[b]=f
def T(x,y,s,a='start',z=16,b=0,m=0,f='#000',i=0):
    return f'<text x="{x:g}" y="{y:g}" text-anchor="{a}" font-size="{z}" fill="{f}" stroke="none"'+(' font-weight="700"' if b else '')+(' font-style="italic"' if i else '')+(' font-family="IBM Plex Mono,Consolas,monospace"' if m else '')+f'>{s}</text>'
def R(x,y,w,h,f='#fff',s=2): return f'<rect x="{x:g}" y="{y:g}" width="{w:g}" height="{h:g}" fill="{f}" stroke="#000" stroke-width="{s}"/>'
def P(d,f='none',s=2,x=''): return f'<path d="{d}" fill="{f}" stroke="#000" stroke-width="{s}" {x}/>'
def A(*p,s=2):   # an arrow along points, each step straight across or down
    k=10; (x1,y1),(x2,y2)=p[-2],p[-1]; dx=(x2>x1)-(x2<x1); dy=(y2>y1)-(y2<y1)
    head=f'M{x2} {y2}L{x2-k*dx-5*dy} {y2-k*dy-5*dx}L{x2-k*dx+5*dy} {y2-k*dy+5*dx}Z'
    return P('M'+'L'.join(f'{x} {y}' for x,y in [*p[:-1],(x2-k*dx,y2-k*dy)]),s=s)+P(head,'#000',0)
PAT='''<defs><pattern id="{0}h" width="5" height="5" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="5" height="5" fill="#fff"/><path d="M0 0V5" stroke="#000" stroke-width="3"/></pattern>
<pattern id="{0}d" width="5" height="5" patternUnits="userSpaceOnUse"><rect width="5" height="5" fill="#fff"/><circle cx="2.5" cy="2.5" r=".95"/></pattern></defs>'''
def wrap(w,h,title,s,n=''): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" role="img" aria-label="{title}" font-family="Helvetica,Arial,Liberation Sans,sans-serif" stroke-linejoin="round">{PAT.format(n) if n else ""}{s}</svg>'
def inner(n): return re.sub(r'<title>.*?</title>','',re.search(r'<svg[^>]*>(.*)</svg>',open(IM/f'{n}.svg').read(),re.S)[1])
def box(x,y,w,h,*t,inv=0,z=16):
    s=R(x,y,w,h,'#000' if inv else '#fff'); k=len(t); y0=y+h/2-(k-1)*z*.62+z*.36
    for i,l in enumerate(t): s+=T(x+w/2,y0+i*z*1.24,l,'middle',z if i==0 else z-1,i==0,f='#fff' if inv else '#000')
    return s

def cover():
    s=''   # a listing on fan-fold paper, a card, a terminal
    L=['ADDRESS  BYTES','00000200 D207 0068 0220','00000206 5810 00B8','0000020A 4120 0001','0000020E 4130 0002','00000212 1A23','00000214 8200 0218','','00000218 000A0000','         0000600D']
    s+=P('M10 40H318V300L300 292L282 300L264 292L246 300L228 292L210 300L192 292L174 300L156 292L138 300L120 292L102 300L84 292L66 300L48 292L30 300L10 292Z','#fff')
    for i in range(9): s+=f'<circle cx="22" cy="{58+i*27}" r="4" fill="#fff" stroke="#000" stroke-width="1.5"/><circle cx="306" cy="{58+i*27}" r="4" fill="#fff" stroke="#000" stroke-width="1.5"/>'
    s+=P('M36 40V296M292 40V296',s=1)
    for i,l in enumerate(L): s+=T(48,68+i*23,l.replace(' ','&#160;'),z=15,m=1,b=i==0)
    s+=A((332,168),(384,168),s=3)+f'<g transform="translate(396 92) scale(.55)">{inner("card")}</g>'
    s+=T(550,248,'705 cards','middle',17)+A((716,168),(768,168),s=3)
    s+=f'<g transform="translate(770 20) scale(1.12)">{inner("terminal")}</g>'
    return wrap(1072,316,'An assembler listing becomes a punched card, and the card becomes a running system on a terminal',s)
def loop():
    s=T(8,24,'ErnieTech',z=19,b=1)+T(90,206,'Claude',z=19,b=1)+P('M0 176H720',s=1.5,x='stroke-dasharray="2 5"')
    s+=box(8,44,150,92,'Asks','a question, a wish,','a complaint')+box(560,44,152,92,'Runs it','on Windows, and','looks closely')
    X=[8,152,296,440,584]; t=[('Reads','What is','behind it?'),('Decides','or asks one','question'),('Writes','assembler','and tests'),('Tests','old and new,','two Hercules'),('Packs','with steps','to try')]
    for x,q in zip(X,t): s+=box(x,224,128,92,*q)
    for a,b in zip(X,X[1:]): s+=A((a+128,270),(b,270))
    s+=A((72,136),(72,224))+A((648,224),(648,136))+A((560,90),(158,90))+T(359,80,'"Works great." or "Shouldn\'t that be ...?"','middle',16,i=1)
    s+=A((504,316),(504,346),(360,346),(360,316))+T(432,366,'a test fails','middle',15)
    return wrap(720,374,'ErnieTech asks, Claude reads, decides, writes, tests and packs, and ErnieTech runs it and asks again',s)
GROW=[l.split() for l in '''1 41 3
2 172 7
3 397 20
4 531 27
5 859 47
6 1136 71
7 1573 98
8 1926 117
9 3174 190
10 3635 214
11 4402 257
12 6585 372
13 7098 404
14 7909 463
15 8479 501
16 8941 528
17 9242 554
18 9293 557
19 9411 563
20 10247 627
21 11010 688
1.0 11100 694
1.1 11245 705'''.split('\n')]
NEW={'4':'prompt','6':'disk','7':'files','9':'jobs','11':'terminals','12':'editor','14':'passwords','20':'SYSSTAT'}
def growth():
    s='';x0=66;y0=350;k=290/12000
    for v in range(0,12001,3000): s+=P(f'M{x0} {y0-v*k:g}H720',s=.8 if v else 2)+T(x0-8,y0-v*k+5,f'{v:,}','end',14)
    for i,(m,l,c) in enumerate(GROW):
        x=x0+8+i*28.2; h=int(l)*k; s+=R(x,y0-h,18,h,'#000',0)+T(x+9,y0+20,m,'middle',13)
        if m in NEW: s+=f'<text transform="translate({x+14:g} {y0-h-8:g}) rotate(-90)" font-size="15" stroke="#fff" stroke-width="5" paint-order="stroke">{NEW[m]}</text>'
    s+=T(x0+8,y0+42,'Milestones 1 to 21, then versions 1.0 and 1.1',z=15)
    return wrap(730,398,'Lines of source at each version, from 41 at milestone 1 to 11,245 at version 1.1',s)
def pipe():
    s=''
    B=[(4,'syscore.asm','the source,','11,245 lines'),(196,'syscore.img','the bytes'),(388,'syscore.deck','705 cards'),(580,'system.disk','111 blocks')]
    for x,*t in B: s+=box(x,40,136,84,*t)
    for x,t in [(140,'asma.py'),(332,'mkdeck.py'),(524,'install')]: s+=A((x,82),(x+56,82))+T(x+28,30,t,'middle',14,m=1)
    s+=box(196,178,136,58,'syscore.lst','the listing')+A((168,82),(168,207),(196,207))
    s+=R(388,206,328,50,'#000')+T(552,237,'Memory of the mainframe','middle',17,1,f='#fff')
    s+=A((456,124),(456,206))+A((648,124),(648,206))+T(466,170,'ipl 00c',z=14,m=1)+T(640,170,'ipl 120','end',14,m=1)
    return wrap(720,262,'The assembler makes an image and a listing, mkdeck makes cards, and install puts the system on the disk. Both cards and disk can be loaded into memory.',s)
MOD=[(0x1000,'SYSCORE','Start, prompt, programs, jobs, disk'),(0x34F8,'','Constants, tables, help and messages'),(0x5DF0,'TERMADM','3270 screens'),(0x7270,'EDITADM','The editor'),(0x9018,'PRTADM','The printer'),(0x98F8,'INFOADM','SYSSTAT and PROFILE'),(0xAA88,'NAMEADM','COPY, RENAME, PERMIT'),(0xB570,'MSGADM','SEND'),(0xBA78,'USERADM','Logon, passwords, users'),(0xCE40,'JOBADM and more','jobs, REXX, EXPLAIN'),(0xE948,'','The boot block, for INSTALL'),(0xEB48,None,'')]
def parts():
    s='';k=520/(0xF000-0x1000);y0=14;last=0
    Y=lambda a:y0+(a-0x1000)*k
    for (a,n,t),(b,_,_) in zip(MOD,MOD[1:]):
        y=Y(a);h=(b-a)*k; s+=R(70,y,150,h,'#000' if n=='SYSCORE' else 'url(#ph)' if a==0x34F8 else '#fff',1.6)
        ty=max(y+h/2+5,last+20); last=ty; s+=P(f'M220 {y+h/2:g}H232L244 {ty-5:g}H252',s=1)
        if y-(0 if a==0x1000 else 0)>=0: s+=T(62,y+(5 if a!=0xE948 else 0),f'{a:X}','end',14,m=1) if h>11 or a in(0xE948,) else ''
        s+=T(258,ty,(f'<tspan font-weight="700">{n}</tspan>&#160; ' if n else '')+t,z=16)
    s+=R(70,Y(0xEB48),150,(0xF000-0xEB48)*k,'url(#pd)',1.6)+T(62,Y(0xF000)+5,'F000','end',14,m=1)+T(258,last+22,'Room to grow: 1,208 bytes',z=16)
    s+=P(f'M590 {Y(0x1000):g}H602V{Y(0x4000):g}H590')+T(612,Y(0x2800)-4,'12 KB, seen by')+T(612,Y(0x2800)+16,'three registers')
    s+=P(f'M590 {Y(0x5DF0):g}H602V{Y(0xE948):g}H590')+T(612,Y(0xA400)-4,'each part has a')+T(612,Y(0xA400)+16,'base of its own')
    return wrap(736,552,'The parts of the core in memory from address 1000 to F000',s,'p')
def idle():
    s=box(4,60,150,84,'Asleep','the wait bit is on',inv=1)+box(232,60,150,84,'IOINT','makes a note,','clears the wait bit')+box(460,60,150,84,'The loop','who was it?')
    s+=box(460,206,150,64,'The work','one command')+box(4,206,150,64,'Anything else?','if not, sleep',z=15)
    s+=A((154,102),(232,102))+T(193,40,'a key is pressed:','middle',15)+T(193,56,'interrupt','middle',15)
    s+=A((382,102),(460,102))+T(421,40,'back to where','middle',15)+T(421,56,'it slept','middle',15)
    s+=A((535,144),(535,206))+A((460,238),(154,238))+T(307,228,'done: show the prompt','middle',15)+A((79,206),(79,144))
    return wrap(616,276,'Asleep, an interrupt, a note, the loop, one command, and asleep again',s)
def wall():
    s=R(4,30,250,250)+T(129,58,'PICO/OS','middle',19,1)+T(129,82,'key 0: may do anything','middle',15)
    s+=R(466,30,250,250,'url(#wd)')+R(478,42,226,72)+T(591,70,'A program','middle',19,1)+T(591,94,'key 8, 64 KB of its own','middle',15)
    s+=R(28,112,200,54)+T(128,135,'its own memory','middle',15)+T(128,154,'0 to FFFF, 30000 up','middle',14,m=1)
    s+=R(28,196,200,60,'#000')+T(128,222,'10 services','middle',17,1,f='#fff')+T(128,243,'checks every address','middle',14,f='#fff')
    s+=P('M360 14V206M360 246V292',s=7)
    s+=P('M466 140H376')+P('M386 128L372 152M372 128L386 152',s=4)+R(478,128,226,28)+T(591,147,'writes to 1000','middle',15)+T(352,144,'program check','end',14)
    s+=A((466,216),(228,216))+A((228,238),(466,238))+R(478,206,226,44)+T(591,226,'SVC 1: please','middle',15)+T(591,243,'print this line','middle',15)
    s+=T(360,312,'the hardware','middle',15,i=1)
    return wrap(720,320,'A program with key 8 cannot write into PICO/OS. It can ask for services with SVC.',s,'w')
def hash():
    s=box(4,20,130,46,'Password')+box(4,86,130,58,'Salt','the time')
    s+=box(236,46,150,70,'SHA-256','64 rounds',inv=1)+A((134,43),(185,43),(185,66),(236,66))+A((134,115),(185,115),(185,98),(236,98))
    s+=A((386,81),(486,81))+T(436,71,'32 bytes','middle',15)+box(486,46,220,70,'Stored in PICO1.USERS','the salt and 32 bytes')
    s+=A((311,116),(311,164))+P('M311 164H420V100H386',s=2)+P('M386 100L397 95V105Z','#000',0)+T(311,188,'again, with the same salt: 1,000 times in all','middle',15)
    return wrap(712,198,'Password and salt go through SHA-256 a thousand times, and the result is stored',s)
def cell(b,n):
    if b<130:
        if b in(0,1): return '#000'
        if 56<=b<72: return f'url(#{n}h)'
        return '#000' if b<128 else '#fff'
    return f'url(#{n}h)' if b in OF else f'url(#{n}d)' if b in D['full'] else '#fff'
def diskmap():
    s='';c=9.6;x0=52;y0=26
    for r in range(64):
        for a,b in runs_by(range(r*64,r*64+64),lambda q:cell(q,'k')): 
            if a[1]!='#fff': s+=f'<rect x="{x0+(a[0]%64)*c:g}" y="{y0+r*c:g}" width="{b*c:g}" height="{c}" fill="{a[1]}"/>'
    s+='<path d="'+''.join(f'M{x0+i*c:g} {y0}v{64*c:g}M{x0} {y0+i*c:g}h{64*c:g}' for i in range(65))+'" stroke="#000" stroke-width=".35" fill="none"/>'+R(x0,y0,64*c,64*c,'none',2.4)
    for r in range(0,64,8): s+=T(x0-6,y0+r*c+9,r*64,'end',13,m=1)
    s+=T(x0-6,y0+63*c+9,4032,'end',13,m=1)+T(x0,18,'0',z=13,m=1)+T(x0+64*c,18,'63','end',13,m=1)
    X=x0+64*c; Y=lambda b:y0+(b/64)*c
    def L(b0,b1,ty,*t):
        nonlocal s
        a,b=Y(b0)+1,Y(b1)-1; s+=P(f'M{X+5} {a:g}H{X+11}V{b:g}H{X+5}M{X+11} {(a+b)/2:g}L{X+26} {ty-5:g}H{X+32}',s=1.4)
        for i,l in enumerate(t): s+=T(X+38,ty+i*19,l,z=16,b=i==0)
    L(0,128,34,'PICO/OS itself','the core, black','the file list, hatched'); L(130,480,112,'18 files come with it','among them the log, REXX','and the explanations'); L(512,4096,380,'Free','3,733 blocks in all,','about 1,866 KB')
    yk=640-150
    for i,(f,t) in enumerate([('#000','the system'),('url(#kh)','the file list, or a file'),('url(#kd)','free, but with old text'),('#fff','free and empty')]): s+=R(X+38,yk+i*28,18,18,f,1.4)+T(X+64,yk+14+i*28,t,z=15)
    return wrap(906,652,'All 4,096 blocks of the system disk as small squares, 64 in a row',s,'k')
def runs_by(it,f):
    o=[]
    for q in it:
        v=f(q)
        if o and o[-1][0][1]==v and v!='#fff': o[-1][1]+=1
        else: o.append([(q,v),1])
    return o
def system():
    s='';c=26;x0=48;y0=8
    for b in range(130):
        r,q=divmod(b,26); x,y=x0+q*c,y0+r*(c+6); k=cell(b,'y'); s+=R(x,y,c,c,k,1.2).replace('stroke="#000"','stroke="#fff"' if k=='#000' else 'stroke="#000"')
        if b in(0,1): s+=T(x+13,y+18,'BL'[b],'middle',15,1,f='#fff')
        elif b in(2,72): s+=T(x+13,y+18,'C','middle',15,1,f='#fff')
        elif b==56: s+=R(x+3,y+3,20,20,'#fff',0)+T(x+13,y+18,'F','middle',15,1)
    for r in range(5): s+=T(x0-8,y0+r*(c+6)+18,r*26,'end',14,m=1)
    y=190
    for i,(k,t) in enumerate([('B','boot block'),('L','copy of the loader'),('C','core, in two parts'),('F','file list')]):
        x=x0+i*172; inv=k!='F'; s+=R(x,y,c,c,'#000' if inv else 'url(#yh)',1.2)+('' if inv else R(x+3,y+3,20,20,'#fff',0))+T(x+13,y+18,k,'middle',15,1,f='#fff' if inv else '#000')+T(x+34,y+18,t,z=15)
    return wrap(730,224,'Blocks 0 to 129: boot block, loader, core, file list, core, and two free blocks',s,'y')
def history():
    s='';x0=150;k=570/136
    V=[('Milestone 6',[(0,17,'c')],64,None),('Milestone 7',[(0,17,'c'),(64,72,'l')],72,72),('Milestone 9',[(0,2+30,'c'),(56,72,'l')],72,72),('Milestone 12',[(0,56,'c'),(56,72,'l'),(72,77,'c')],104,104),('Milestone 18',[(0,56,'c'),(56,72,'l'),(72,105,'c')],130,130),('Version 1.1',[(0,56,'c'),(56,72,'l'),(72,128,'c')],130,130)]
    import math
    nb={'Milestone 6':5680,'Milestone 7':7840,'Milestone 9':15200,'Milestone 12':29760,'Milestone 18':44560,'Version 1.1':56400}
    for i,(n,P_,sysend,ff) in enumerate(V):
        y=30+i*46; blocks=math.ceil((nb[n]-240)/512); s+=T(4,y+20,n,z=16,b=1)
        s+=R(x0,y,sysend*k,28,'#fff',1.6)
        if ff: s+=R(x0+ff*k,y,(136-ff)*k,28,'url(#zd)',1.6)
        for a,b,t in P_:
            if t=='c' and a==0: b=min(2+blocks,56)
            if t=='c' and a==72: b=72+blocks-54
            s+=R(x0+a*k,y,(b-a)*k,28,'#000' if t=='c' else 'url(#zh)',1.6)
    for b in(0,56,72,104,130): s+=P(f'M{x0+b*k:g} 22V28',s=1.4)+T(x0+b*k,16,b,'middle',14,m=1)
    y=314
    for x,f,t in[(150,'#000','PICO/OS'),(270,'url(#zh)','the file list'),(410,'#fff','kept free'),(530,'url(#zd)','files')]: s+=R(x,y,18,18,f,1.4)+T(x+26,y+14,t,z=15)
    return wrap(730,340,'The front of the disk in milestones 6, 7, 9, 12, 18 and in version 1.1',s,'z')
def hexrow(s,x,y,data,w,z=16,marks=()):
    for i,b in enumerate(data): inv=i in marks; s+=R(x+i*w,y,w,30,'#000' if inv else '#fff',1.2)+T(x+(i+.5)*w,y+20.5,f'{b:02X}','middle',z,m=1,f='#fff' if inv else '#000')
    return s
def brace(x1,x2,y,*t,z=15):
    m=(x1+x2)/2; s=P(f'M{x1+3:g} {y}v6H{x2-3:g}v-6M{m:g} {y+6}v6',s=1.4)
    for i,l in enumerate(t): s+=T(m,y+27+i*18,l,'middle',z,b=i==0)
    return s
def boot():
    d=D['data'];w=30;s=''
    for r in range(4): s=hexrow(s,60,12+r*84 if r==0 else 12+r*84,d[r*8:r*8+8],w,17); s+=T(50,32+r*84,r*8,'end',15,m=1)
    N=[('A PSW: begin here','000818','address 818, in 31-bit mode'),('An order for the channel','','read, to 000800, 0200 bytes (512)'),('Not used','',''),('The first instruction','','LA 15,X\'800\', and the next one begins')]
    for r,(a,_,b) in enumerate(N): s+=T(324,27+r*84,a,z=17,b=1)+T(324,49+r*84,b,z=16)
    s+=brace(60,180,44,'the sticky note')+brace(180,300,44,'the bookmark')
    s+=brace(60,90,128,'read')+brace(90,180,128,'to where')+brace(180,240,128,'flags')+brace(240,300,128,'length')
    s+=brace(60,180,296,'LA')+brace(180,300,296,'MVC ...')
    return wrap(640,336,'The first 32 bytes of block 0 with their meaning',s)
def chain():
    s=T(80,20,'Disk','middle',18,1)+T(560,20,'Memory','middle',18,1)
    B=[(0,'0','boot block',34,30,'#fff'),(1,'1','loader',64,30,'#000'),(2,'2 to 55','core',94,96,'#000'),(56,'56 to 71','file list',190,40,'url(#ch)'),(72,'72 to 127','core',230,100,'#000')]
    for _,b,t,y,h,f in B: s+=R(60,y,120,h,f)+(R(80,y+h/2-11,80,22,'#fff',0) if 'url' in f else '')+T(120,y+h/2+5,t,'middle',15,1,f='#fff' if f=='#000' else '#000')+T(52,y+h/2+5,b,'end',14,m=1)
    M=[('200',34,26,'#000',''),('800',72,26,'#fff','boot block'),('1000',118,96,'#000',''),('7C00',214,100,'#000',''),('F000',330,22,'url(#cd)','')]
    for a,y,h,f,t in M: s+=R(480,y,130,h,f)+T(618,y+15,a,z=14,m=1)+(T(545,y+18,t,'middle',15,1) if t else '')
    s+=T(545,170,'core','middle',15,1,f='#fff')+T(545,268,'core','middle',15,1,f='#fff')
    s+=A((180,46),(400,46),(400,85),(480,85))+T(190,40,'the hardware, before',z=14,i=1)
    s+=A((180,79),(330,79),(330,60),(440,60),(440,47),(480,47)) if 0 else P('M180 79H372V54H428V47H470')+P('M480 47L470 42V52Z','#000',0)+T(190,73,'1 block',z=14)
    s+=A((180,150),(480,150))+T(330,142,'54 blocks','middle',14)+A((180,280),(480,280))+T(330,272,'56 blocks','middle',14)
    s+=T(330,214,'the list is skipped','middle',14,i=1)
    s=f'<g transform="translate(34 0)">{s}</g>'
    return wrap(710,358,'Block 1 goes to address 200, blocks 2 to 55 to address 1000 and blocks 72 to 127 to 7C00',s,'c')
def entry():
    e=bytes.fromhex(next(f for f in FILES if f['name']=='PICO1.HELLO.REXX')['raw']); w=38;x0=54;s=''
    Y=[10,44,78,156]; 
    for r in range(4):
        s=hexrow(s,x0,Y[r],e[r*16:r*16+16],w,17); s+=T(x0-10,Y[r]+20,r*16,'end',15,m=1)
    t='PICO1.HELLO.REXX'
    s+=brace(x0,x0+12*w,110,'the name: 44 places, filled up with blanks')+brace(x0+12*w,x0+16*w,110,'first block: 210')
    f=[(0,1,'kind'),(2,4,'blocks'),(4,8,'bytes: 62'),(8,12,'when it was saved'),(12,16,'who may read it')]
    for a,b,l in f: s+=brace(x0+a*w,x0+b*w,188,l)
    return wrap(672,226,'The 64 bytes of the entry for PICO1.HELLO.REXX with the meaning of each part',s)
def text():
    b=D['data'][210*512:210*512+68]; w=34;s='';x0=46; end=62
    for i,v in enumerate(b[:68]):
        r,q=divmod(i,17); x,y=x0+q*w,8+r*62; inv=i in(0,43); ch=bytes([v]).decode('cp037') if not inv and i<end else ''
        s+=R(x,y,w,28,'#000' if inv else '#fff',1.2)+T(x+w/2,y+19.5,f'{v:02X}','middle',15,m=1,f='#fff' if inv else '#000')
        s+=T(x+w/2,y+46,{0:'42',43:'18'}.get(i,'&lt;' if ch=='<' else ch if ch!=' ' else '&#183;') if i<end else '','middle',17,b=1 if inv else 0,m=1)
    for r in range(4): s+=T(x0-8,8+r*62+19,r*17,'end',14,m=1)
    s+=T(x0,268,'Black: the length of the line that follows. A dot is a blank. After byte 61, the file is over.',z=14)
    return wrap(632,276,'The bytes of HELLO.REXX with the letters below them',s)
def follow():
    s=box(4,14,190,44,'show pico1.hello.rexx',z=16)
    s+=T(4,100,'1  Read blocks 56 to 71: the list',z=16,b=1)
    for i in range(16): s+=R(4+i*20,112,20,24,'#000' if i==1 else 'url(#fh)',1.2)
    s+=T(4,170,'2  Look for the name',z=16,b=1)
    for i,(t,inv) in enumerate([('PICO1.REXX.PROG',0),('PICO1.HELLO.REXX',1),('PICO1.PRIMES.REXX',0)]): s+=R(4,182+i*28,206,28,'#000' if inv else '#fff',1.4)+T(12,201+i*28,t,z=14,m=1,f='#fff' if inv else '#000')
    s+=A((210,224),(280,224))+T(290,216,'block 210,',z=16)+T(290,236,'1 block, 62 bytes',z=16)
    s+=T(380,30,'3  Read block 210',z=16,b=1)+A((340,200),(340,56),(380,56))
    for i in range(12): s+=R(380+i*24,44,24,24,cell(204+i,'f') if i!=6 else '#000',1.2)
    s+=T(392,84,'204','middle',13,m=1)+T(528,84,'210','end',13,m=1)
    s+=T(440,126,'4  Lengths become lines',z=16,b=1)+A((536,68),(536,108))
    s+=R(440,140,268,64,'#000')+T(452,166,'/* HELLO: the traditi...',z=15,m=1,f='#fff')+T(452,190,"SAY 'Hello, World'",z=15,m=1,f='#fff')
    return wrap(716,272,'From the command to the list, to block 210 and to the screen',s,'f')
def files():
    s='';c=17.5;x0=48;y0=8;n=36;a0=130;a1=490
    for b in range(a0,a1):
        r,q=divmod(b-a0,n); s+=R(x0+q*c,y0+r*38,c,20,cell(b,'g'),.8)
    for r in range((a1-a0)//n): s+=T(x0-7,y0+r*38+15,a0+r*n,'end',13,m=1)
    for f in FILES:
        if f['kind']=='core': continue
        for b in(f['start'],): 
            r,q=divmod(b-a0,n); s+=P(f'M{x0+q*c:g} {y0+r*38-1:g}v22',s=2.4)
        if f['blocks']>=8:
            t=f['name'].replace('PICO1.',''); r,q=divmod(f['start']-a0,n); e=q>30; s+=T(x0+(n if e else q)*c+1,y0+r*38+33,t,'end' if e else 'start',z=12.5,b=1)
    r,q=divmod(194-a0,n); s+=T(x0+q*c+1,y0+r*38+33,'11 short files',z=12.5,b=1)
    return wrap(688,y0+10*38,'The files on blocks 130 to 489',s,'g')
def swap():
    s=''
    for i,(at,old,t) in enumerate([(199,None,'Copied: 1st version'),(200,199,'Changed: 2nd version'),(199,200,'Changed: 3rd version')]):
        y=30+i*62; s+=T(4,y+20,t,z=16,b=1)
        for j,b in enumerate(range(196,204)):
            x=210+j*52; f='#000' if b==at else 'url(#sd)' if b==old else 'url(#sh)' if b in OF else '#fff'
            s+=R(x,y,52,30,f,1.4)+(T(x+26,y+21,i+1,'middle',17,1,f='#fff') if b==at else '')
            if i==0: s+=T(x+26,20,b,'middle',14,m=1)
        if old: s+=A((210+(old-196)*52+26,y+44),(210+(at-196)*52+26,y+44))
    s+=T(4,222,'Hatched blocks belong to other files. Dots: the version before, free now.',z=15)
    return wrap(632,230,'The file is in block 199, then 200, then 199 again',s,'s')
def rig():
    s=box(4,30,150,76,'Test script','types and waits')+box(236,30,150,76,'s3270','a terminal','without a window')+box(468,30,150,76,'Hercules','with PICO/OS',inv=1)
    s+=A((154,56),(236,56))+A((236,82),(154,82))+T(195,48,'keys','middle',14)+T(195,100,'screen','middle',14)+P('M396 68H458')+P('M386 68L396 63V73ZM468 68L458 63V73Z','#000',0)
    s+=box(4,176,150,76,'Model','a list of lines','in Python')+A((68,106),(68,176))+A((98,176),(98,106))+T(60,146,'the same','end',14)+T(108,146,'equal?',z=15,b=1)
    s+=box(468,176,150,76,'system.disk')+A((543,106),(543,176))+T(553,146,'save',z=14)
    s+=A((468,226),(154,226))+T(311,216,'read directly, without PICO/OS','middle',15)
    return wrap(622,258,'A script types through s3270, compares the screen with a model, and reads the disk directly',s)
F=dict(cover=cover,loop=loop,growth=growth,pipe=pipe,parts=parts,idle=idle,wall=wall,hash=hash,disk=diskmap,sysarea=system,history=history,boot=boot,chain=chain,entry=entry,text=text,follow=follow,files=files,swap=swap,rig=rig)
def svg(n): return F[n]()
