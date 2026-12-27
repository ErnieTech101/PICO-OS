from t3 import *
v=sys.argv[1]; port=7000+int(v)+10*int(sys.argv[2])
rc='ipl 000c\npause 2\n/install\npause 1\n/adduser dave\npause 1\n/copy pico1.log a.log\npause 1\n/copy pico1.core x\npause 1\n/rename pico1.log z\npause 1\n/append pico1.edit.text pico1.log\npause 30\nquit\n'
h=H('cp'+sys.argv[2],v,rc,port,'m20.disk'); time.sleep(9); a=T(port,open(f't/cp{sys.argv[2]}{v}/a','w'),model='3'); W=.25
P={'1':['save notes','first line','second line','.','copy notes old','show old','copy notes old','copy notes notes','copy pico1.demo.job mydemo','submit mydemo check','copy pico1.hello.prog hi','run hi','copy pico1.hello.prog hi.text','copy notes x.prog','copy','copy notes a b','copy nosuch x','copy pico1.log x','copy pico1.users x','copy notes pico1.x','copy eve.a.text x','copy notes a/b','rename old older','rename older','list dave','explain pds044'],
'2':['save notes','first line','second line','.','save diary','dear diary','.','append notes diary','show diary','append diary diary','show diary','save one','x','.','append one diary','append notes nosuch','append notes','append notes diary x','append notes pico1.edit.text','append pico1.hello.prog diary.text','copy pico1.hello.prog hi','append notes hi.prog','append pico1.edit.text diary','append pico1.topics.text diary','append pico1.topics.text diary','append pico1.log diary','list dave','append pico1.demo.job diary.text','explain concat','explain pds047','profile']}[sys.argv[2]]
for x in ['dave','pass1','pass1']+P: a.do(x,wait=W)
h.p.terminate()
