from t3 import *
v=sys.argv[1]
rc='ipl 000c\npause 2\n/load x\npause 0\n'
c=['ipl 000c','/install']
for p in('oops','copy'): pass
c+=['devinit 000c oops.deck ebcdic','/load oops']
for j in('v1','v2'): c+=[f'devinit 000c {j}.job ascii',f'/load {j}.job']
c+=['/submit demo check','/submit v1 explain','/submit v1','/show diary','/submit v2 check','/submit v2 explain','/submit v2','/submit v1 what','/submit v1 explain   ','/submit','/list']
for i in range(1,10): c+=[f'devinit 000c v3{i}.job ascii','/submit']
c+=['/halt']
rc=''.join(x+'\npause %s\n'%(3 if 'ipl' in x else 1) for x in c)+'quit\n'
h=H('v',v,rc,5300+int(v),'m14.disk'); h.p.wait()
