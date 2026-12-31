"""Line drawings for the hardware guide: black on white, like old IBM manuals. svg(name) gives one."""
import re
from pathlib import Path
IM=Path(__file__).resolve().parent.parent.parent/'docs/images'
def T(x,y,s,a='start',z=17,b=0,m=0,f='#000'):
    return f'<text x="{x}" y="{y}" text-anchor="{a}" font-size="{z}" fill="{f}" stroke="none"{" font-weight=\"700\"" if b else ""}{" font-family=\"IBM Plex Mono,Consolas,monospace\"" if m else ""}>{s}</text>'
def R(x,y,w,h,f='#fff',s=2): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{f}" stroke="#000" stroke-width="{s}"/>'
def P(d,f='none',s=2,x=''): return f'<path d="{d}" fill="{f}" stroke="#000" stroke-width="{s}" {x}/>'
def A(x1,y1,x2,y2,s=2):   # an arrow, straight across or straight down
    k=10; dx=(x2>x1)-(x2<x1); dy=(y2>y1)-(y2<y1)
    head=f'M{x2} {y2}L{x2-k*dx-5*dy} {y2-k*dy-5*dx}L{x2-k*dx+5*dy} {y2-k*dy+5*dx}Z'
    return P(f'M{x1} {y1}L{x2-k*dx} {y2-k*dy}',s=s)+P(head,'#000',0)
def wrap(box,title,s): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{box}" role="img" aria-label="{title}" font-family="Helvetica,Arial,Liberation Sans,sans-serif" stroke-linejoin="round">{s}</svg>'
def inner(n): return re.sub(r'<title>.*?</title>','',re.search(r'<svg[^>]*>(.*)</svg>',open(IM/f'{n}.svg').read(),re.S)[1])
def machine(n,title,spots):
    s=inner(n)
    for i,(x,y,tx,ty) in enumerate(spots,1):
        s+=P(f'M{x} {y}L{tx} {ty}',s=1.5)+f'<circle cx="{tx}" cy="{ty}" r="2.5"/><circle cx="{x}" cy="{y}" r="9.5" fill="#fff" stroke="#000" stroke-width="1.6"/>'+T(x,y+4.6,i,'middle',13,1)
    return wrap('-20 10 300 232',title,s)

def room(): return wrap('0 20 1010 635','A processor connected with a console, a card reader, terminals, a disk and a printer',inner('system'))
def path():
    s=''; X=[4,214,424]
    for x,n,a in zip(X,['Processor','Channel','Control unit'],['calculates','carries data','knows disks']):
        s+=R(x,40,140,74)+T(x+70,72,n,'middle',19,1)+T(x+70,97,a,'middle',16)
    s+=R(462,176,64,40)+R(462,222,64,40)+T(494,202,'disk','middle',16)+T(494,248,'disk','middle',16)
    s+=A(144,62,214,62)+A(214,94,144,94)+T(179,52,'orders','middle',15)+T(179,118,'interrupt','middle',15)
    s+=P('M354 77H424')+P('M494 114V176')
    s+=T(4,190,'The processor gives its orders and',z=17)+T(4,212,'goes on with other work. The interrupt',z=17)+T(4,234,'tells it that the data is there.',z=17)
    return wrap('0 24 568 246','The processor gives orders to a channel, the channel talks to a control unit, and the control unit runs the disks',s)
def inside():
    s=T(4,22,'PSW',z=19,b=1)+R(4,34,130,42)+R(134,34,130,42)+T(69,61,'020A0000','middle',19,1,1)+T(199,61,'800011DE','middle',19,1,1)
    s+=T(69,98,'sticky note','middle',16)+T(199,98,'bookmark','middle',16)
    s+=T(4,146,'Registers',z=19,b=1)
    for i in range(16): x=4+i%4*65; y=158+i//4*32; s+=R(x,y,65,32)+T(x+32,y+22,i,'middle',16)
    s+=T(4,310,'16 hands, one number in each',z=16)
    s+=T(390,22,'Memory',z=19,b=1)
    rows=[('0','PSWs, work areas'),('1000','PICO/OS'),('','...'),('11DE','next instruction'),('','...'),('20000','your program'),('','...'),('FFFFFF','the last byte')]
    for i,(a,t) in enumerate(rows):
        y=34+i*33; b=i==3; s+=R(390,y,166,33,'#000' if b else '#fff')+T(473,y+22,t,'middle',16,f='#fff' if b else '#000')+T(382,y+22,a,'end',15,0,1)
    s+=P('M264 55H296V149.5H322')+P('M334 149.5L323 144V155Z','#000',0)
    return wrap('0 2 562 316','The bookmark in the PSW points to the next instruction in memory. Beside it are the 16 registers.',s)
def card():
    s=f'<g transform="translate(40 0)">{inner("card")}</g>'
    for r,y in zip(['12','11','0']+list('123456789'),[34+i*14.6 for i in range(12)]): s+=T(34,y+9.5,r,'end',12.5)
    return wrap('8 -2 594 220','A punched card with the words HELLO WORLD',s)
def arms():
    s=''
    for i in range(4):
        y=60+i*46; s+=f'<ellipse cx="190" cy="{y}" rx="170" ry="15" fill="#fff" stroke="#000" stroke-width="2"/>'
        if i<3: s+=R(176,y+4,28,42,'#000',0)
        else: s+=f'<ellipse cx="190" cy="{y}" rx="15" ry="4"/>'
    s=''.join(R(176,y,28,50,'#000',0) if 0 else '' for y in [0])
    # from the bottom up, so that each disk covers the shaft of the one below
    s+=R(174,222,32,34,'#000',0)
    for i in range(3,-1,-1):
        y=60+i*48; s+=f'<ellipse cx="190" cy="{y+5}" rx="170" ry="17" fill="#fff" stroke="#000" stroke-width="2"/><ellipse cx="190" cy="{y}" rx="170" ry="17" fill="#fff" stroke="#000" stroke-width="2"/>'
        s+=R(176,y-(30 if i else 26),28,(30 if i else 26),'#000',0)+f'<ellipse cx="190" cy="{y}" rx="14" ry="3.5"/>'
        s+=P(f'M296 {y-8}L420 {y-14}V{y-4}Z','#fff')+R(290,y-9,16,7,'#000',0)
    s+=R(420,26,46,190)+T(443,126,'arms','middle',16)
    s+=A(396,240,466,240)+A(466,240,396,240)+T(431,264,'in and out','middle',16)
    s+=P('M298 47L330 14',s=1.5)+T(334,16,'head',z=17)+T(190,276,'turns all the time','middle',16)
    return wrap('10 -2 470 286','Disks on a shaft, with an arm and a head for each',s)
def screen():
    s=R(4,44,150,150)+T(79,112,'Mainframe','middle',19,1)+T(79,136,'forgets you','middle',15)+T(79,154,'until Enter','middle',15)
    s+=R(396,30,190,128,'#000')+T(410,56,'Name',z=17,m=1,f='#fff')+T(410,84,'City',z=17,m=1,f='#fff')
    s+=f'<path d="M466 61H572M466 89H572" stroke="#fff" stroke-width="2"/>'+T(468,56,'Anna',z=17,b=1,m=1,f='#fff')+T(468,84,'Oslo',z=17,b=1,m=1,f='#fff')+R(511,72,10,14,'#fff',0)
    s+=T(410,140,'Enter = Send',z=14,m=1,f='#fff')
    s+=P('M410 176H572L586 206H396Z','#fff')+''.join(R(416+i*15+j*-3,181+j*8,10,4.5,'#000',0) for j in range(3) for i in range(10))
    s+=A(154,72,396,72)+T(275,62,'1  A whole screen, like a form','middle',15.5)+A(396,162,154,162)+T(275,152,'3  Only what you typed','middle',15.5)
    s+=T(491,230,'2  You fill it in. All','middle',15.5)+T(491,249,'of this stays here.','middle',15.5)
    return wrap('0 22 594 234','The mainframe sends a screen, you fill it in, and Enter sends back what you typed',s)
def train():
    s=T(4,24,'Hammers',z=17,b=1)+T(4,83,'Paper',z=17,b=1)+T(4,106,'Ribbon',z=17,b=1)+T(4,140,'Letters',z=17,b=1)
    for i in range(12):
        x=100+i*38; hit=i==5; s+=R(x,10+(28 if hit else 0),18,36,'#000' if hit else '#fff')
    s+=P('M90 78H274L299 84L324 78H560',s=3)+P('M90 100H560',s=2,x='stroke-dasharray="7 4"')
    s+=P('M122 118H528A34 34 0 0 1 528 186H122A34 34 0 0 1 122 118Z')
    for i,ch in enumerate('NOPQRSTUVWX'): x=118+i*38-(9 if 0 else 0); s+=R(x,120,26,26)+T(x+13,139,ch,'middle',17,1)
    for i,ch in enumerate('MLKJIHGFEDC'): x=118+i*38; s+=R(x,158,26,26)+T(x+13,177,ch,'middle',17,1)
    s+=A(430,206,330,206)+T(322,212,'the train runs round and round','end',16)
    s+=T(330,34,'',z=1)
    return wrap('0 2 566 220','Hammers behind the paper strike it against the ribbon and the running letters',s)
def boot():
    X=[4,192,380]; W=188; s=''
    for x,h,a,b,c in zip(X,['00080000 80000818','02000800 20000200','00000000 00000000'],['PSW','An order','Not used'],['where to begin: 818','read 512 characters','room for one'],['','and put them at 800','more order']):
        s+=R(x,34,W,42)+T(x+W/2,60,h,'middle',16.5,1,1)+T(x+W/2,24,{4:'0 to 7',192:'8 to 15',380:'16 to 23'}[x],'middle',15)
        s+=P(f'M{x+8} 82V90H{x+W-8}V82')+T(x+W/2,114,a,'middle',18,1)+T(x+W/2,137,b,'middle',16)+T(x+W/2,157,c,'middle',16)
    return wrap('0 6 572 160','Three parts of 8 characters: the PSW, an order to the channel, and an unused order',s)
D=dict(room=room,path=path,inside=inside,card=card,arms=arms,screen=screen,train=train,boot=boot,
 cpu=lambda:machine('processor','The processor',[(-8,66,40,82),(-8,150,70,162),(230,200,165,170)]),
 console=lambda:machine('console','The console',[(75,24,92,46),(180,52,140,86),(-6,118,62,132)]),
 reader=lambda:machine('reader','The card reader',[(222,60,190,82),(40,70,95,88),(222,118,176,131)]),
 disk=lambda:machine('disk','The disk unit',[(-8,72,34,93),(-8,170,60,180)]),
 terminal=lambda:machine('terminal','The terminal',[(22,54,66,84),(-6,134,70,150),(-6,178,40,205)]),
 printer=lambda:machine('printer','The printer',[(50,24,84,50),(-6,112,50,140),(262,168,186,150)]))
svg=lambda n:D[n]()
