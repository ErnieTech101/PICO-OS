from t3 import *
import random,threading,struct
def rdfile(disk,name):
    d=open(disk,'rb').read(); L=d[56*512:72*512]
    for i in range(1,128):
        e=L[i*64:i*64+64]
        if e[:44].decode('cp037').strip()==name:
            st=struct.unpack('>I',e[44:48])[0]; n=struct.unpack('>I',e[52:56])[0]; b=d[st*512:st*512+n]; o=[];p=0
            while p<n: o.append(b[p+1:p+1+b[p]].decode('cp037')); p+=1+b[p]
            return o
def go(v,model,seed,steps):
    R=random.Random(seed); port=4000+int(time.time())%4000+seed*7%900+int(v)*3
    h=None; W='abcdefgh ijk lm nopq  rstuvw xyz ABC 012'
    text=lambda n:''.join(R.choice(W) for _ in range(n)).rstrip()
    m=[('L%d '%i+text(R.randint(0,72 if i%5 else 75))).rstrip() if i%11 else '' for i in range(1,71)]
    name=f'z{model}{seed}_'; fn=f'fz{seed}.txt'; open(fn,'w').write('\n'.join(m)+'\n')
    rc=f'pause 1\nipl 000c\npause 2\ndevinit 000c {fn} ascii\n/load fz.text\npause 1\n/adduser dave\npause 100\nquit\n'
    import shutil as sh
    h=H(name,v,rc,port); sh.copy(fn,h.k); time.sleep(1); 
    log=open(f't/{name}{v}.txt','w'); a=T(port,log,model=model); a.c('Set(aidWait,true)'); time.sleep(5)
    for x in('dave','pass1','pass1'): a.c(f'String("{x}")'); a.c('Enter()'); a.c('Wait(5,Unlock)'); time.sleep(.5)
    rows=20 if model=='2' else 39
    def scr(): return a.c('Ascii()')[0]
    def key(k='Enter'): a.c(k+('()' if '(' not in k else '')); a.c('Wait(5,Unlock)')
    def top(s):
        r=s[2][1:7]
        if r=='******': return 0
        for i in range(2,2+rows):
            if s[i][1:7].strip().isdigit(): return int(s[i][1:7])-i+2
        raise SystemExit('no numbers')
    col=0
    def check(what):
        s=scr(); t=top(s)
        exp=[('******','********** Top of text **********')]+[('%6d'%(i+1),l[col:col+72].rstrip()) for i,l in enumerate(m)]+[('******','********** End of text **********')]
        for r in range(rows):
            want=exp[t+r] if t+r<len(exp) else ('','')
            got=(s[2+r][1:7],s[2+r][8:80].rstrip())
            if (got[0].strip(),got[1])!=(want[0].strip(),want[1]):
                log.write(f'STEP {n} {what}: row {r} got {got} want {want}\n'+'\n'.join(s)+'\n'); log.flush(); raise SystemExit(f'{name}{v} step {n} {what} row {r} got {got} want {want}')
        return s,t
    def mark(line,t,cmd): a.c(f'MoveCursor({2+line-t},1)'); a.c(f'String("{cmd}")')
    n=0
    a.c('String("edit fz")'); key(); t0=time.time(); cnt={}
    try:
      for n in range(steps):
        if time.time()-t0>85: break
        s,t=check('before'); vis=[i for i in range(max(1,t),min(len(m),t+rows-1)+1)]
        op=R.choice('ins ins del del rep copy move dd rr cc mm type type scroll scroll chg pf11'.split())
        if len(m)<30 and op in('del','dd'): op='rep'
        if len(m)>160 and op in('rep','rr','cc','copy'): op='dd'
        cnt[op]=cnt.get(op,0)+1; log.write(f'{n} {op} N={len(m)} col={col}\n')
        N=len(m); L=R.choice(vis)
        if op=='ins':
            L=R.choice([L,0]) if t==0 else L; k=R.randint(1,4); mark(L,t,'i%d'%k if k>1 or R.random()<.5 else 'i'); key()
            new=[text(R.randint(1,60)).strip() or 'q' for _ in range(R.randint(1,k))]
            ind=0
            if L: 
                x=m[L-1][col:col+72]; ind=len(x)-len(x.lstrip()) if x.strip() else 0
                if ind>=71: ind=0
            s=scr(); r=[i for i in range(2,2+rows) if s[i][1:7]=='......']
            r=r[:len(new)]; new=new[:len(r)]
            for q,w in zip(r,new): a.c(f'MoveCursor({q},8)'); a.c(f'String("{w}")')
            a.c('MoveCursor(1,1)'); key()
            m[L:L]=[' '*col+w for w in new]
        elif op in('del','rep'):
            k=R.choice([1,1,2,3,10,12]); mark(L,t,op[0]+(str(k) if k>1 else '')); key()
            if op=='del': del m[L-1:L-1+k]
            else: m[L:L]=[m[L-1]]*k
        elif op in('copy','move','cc','mm'):
            if op in('cc','mm'): L2=R.choice([i for i in vis if i>=L]); 
            else: L2=min(N,L+R.randint(1,5)-1)
            D=R.choice(vis); ab=R.choice('ab'); d=D if ab=='a' else D-1
            on=(L,L2) if op in('cc','mm') else (L,)
            if D in on or (op=='cc' and L==L2) or (op=='mm' and L==L2): continue
            if op[0]=='m' and L<=d<L2: continue
            mark(D,t,ab)
            if op in('cc','mm'): 
                mark(L2,t,op); 
                if R.random()<.5: key(); s=scr(); t=top(s); 
                if not(t<=L<t+rows): 
                    a.c(f'MoveCursor({rows+2},3)'); a.c(f'String("{L}")'); key(); t=top(scr())
                mark(L,t,op)
            else: mark(L,t,op[0]+(str(L2-L+1) if L2>L or R.random()<.3 else ''))
            key(); blk=m[L-1:L2]
            if op[0]=='c': m[d:d]=blk
            elif d<L: m[d:d]=blk; k=len(blk); del m[L-1+k:L2+k]
            else: m[d:d]=blk; del m[L-1:L2]
        elif op in('dd','rr'):
            L2=R.choice([i for i in vis if i>=L and i<L+15]); 
            if L==L2: continue
            k=R.choice([0,2,3]) if op=='rr' else 0
            mark(L,t,op+(str(k) if k else '')); mark(L2,t,op); key()
            if op=='dd': del m[L-1:L2]
            else: m[L2:L2]=m[L-1:L2]*max(1,k)
        elif op=='type':
            for _ in range(R.randint(1,3)):
                L=R.choice(vis); c=R.randint(0,50); w=text(R.randint(1,20)) or 'z'
                a.c(f'MoveCursor({2+L-t},{8+c})'); a.c(f'String("{w}")')
                x=m[L-1].ljust(80); c+=col; m[L-1]=(x[:c]+w+x[c+len(w):]).rstrip()
            key(R.choice(['Enter','PF(7)','PF(8)']))
        elif op=='scroll': key(R.choice(['PF(7)','PF(8)','PF(8)']))
        elif op=='chg':
            x=R.choice(['ab','c','xyz','m n']); y=R.choice(['','Q','WXY','a b'])
            a.c(f'MoveCursor({rows+2},3)'); a.c('EraseEOF()'); a.c("String(\"change '%s' '%s' all\")"%(x,y)); key()
            for i,l in enumerate(m):
                p=0; log.write('') if x not in l.lower() else log.write(f'  {x!r}->{y!r} {i+1} {l!r}\n')
                while 1:
                    q=l.ljust(80).lower().find(x,p)
                    if q<0: break
                    z=l.ljust(80)[:q]+y+l.ljust(80)[q+len(x):]
                    if len(z.rstrip())>80: p=q+len(x); continue
                    l=z[:80].rstrip(); p=q+len(y)
                m[i]=l
        elif op=='pf11': key('PF(11)' if col==0 else 'PF(10)'); col=8-col
      check('last'); key('PF(3)'); a.show('end'); a.c('String("halt")'); a.c('Set(aidWait,false)'); a.c('Enter()'); time.sleep(1); h.p.terminate(); time.sleep(1)
      g=rdfile(h.k+'/system.disk','DAVE.FZ.TEXT'); print(name+v,'steps',n+1,'lines',len(m),'file ok' if g==m else 'FILE DIFFERS',cnt)
      if g!=m: print([ (i,x,y) for i,(x,y) in enumerate(zip(g or [],m)) if x!=y][:3],len(g or []))
    except SystemExit as e: print(e)
    finally: h.p.terminate()
ts=[threading.Thread(target=go,args=(x[0],x[1],int(x[2:]),160)) for x in sys.argv[1:]]; [x.start() for x in ts]; [x.join() for x in ts]
