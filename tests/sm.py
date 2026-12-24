import re,sys
for b in open(sys.argv[1]).read().split('---- ')[1:]:
    L=[l.rstrip() for l in b.split('\n') if l.strip()]
    m=[l for l in L[1:] if re.search(r'P[A-Z]{2}\d{3}[IWES] ',l)]
    e='EDIT DA' in L[1] or 'EDIT PI' in L[1]
    print('*',L[0],'|',('[ed] '+' '.join(L[1].split())[:60]+' ' if e else ''),(m[-1].strip() if m else '' ) if not e or 'PED' in L[2] or 'P' in L[2][:3] else '', '|', L[-1][-20:-10])
