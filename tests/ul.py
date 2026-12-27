from t3 import *
v,d=sys.argv[1:3]; port=6800+int(v)
h=H('ul',v,'ipl 120\npause 40\nquit\n',port,d); time.sleep(3); a=T(port,open(f't/ul{v}/a','w'),model='3')
for x in['dave','pass1','profile','list','logoff','dave','pass1','profile','explain address space','explain pie','explain ucb','explain tso']: a.do(x,wait=.5)
h.p.terminate()
