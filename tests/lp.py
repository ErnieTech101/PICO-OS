from t3 import *
v=sys.argv[1]; port=6900+int(v)
rc='ipl 000c\npause 2\n/install\npause 1\n/adduser dave\npause 1\n/adduser eve\npause 1\n/user eve\npause 1\n/save secret\n/x\n/.\npause 1\n/list e*\npause 1\n/list\npause 30\nquit\n'
h=H('lp',v,rc,port,'m20.disk'); time.sleep(10); a=T(port,open(f't/lp{v}/a','w'),model='3'); W=.3
P=['dave','pass1','pass1']+[y for n in('notes','notes.job','mynotes','a.rexx','banana') for y in(f'save {n}','x','.')]
P+=['list dave.*','list *.text','list *notes*','list notes','list','list *','list    DAVE.*.TEXT  zzz','list *.*.text','list *ana.text','list *anana*na*','list dave','list eve.*','list pico1.core','list *zz*','list **t**','list dave.notes.job*','list '+'a'*60,'list *s','explain list']
for x in P: a.do(x,wait=W)
h.p.terminate()
