"""Make docs/pjl.html from guide.md and shots.json. Needs pandoc.

Usage: python3 manual/pjl/build.py
"""
import html,json,re,subprocess
from pathlib import Path
HERE=Path(__file__).resolve().parent; DOCS=HERE.parent.parent/'docs'
S=open(HERE/'guide.md').read(); O=json.load(open(HERE/'shots.json')); VER='Version 1.0'
cap=lambda m:m.split('|')[-1].rstrip(']').strip()
# the job HELLO as boxes inside each other, as on the website
row=lambda n,c,t:f'<p><b>{n}</b><kbd>{c}</kbd><span>{t}</span></p>'
BOX=('<div class="job">'+row('Job','//HELLO JOB','The first line gives the job a name.')
 +'<div>'+row('Step','//STEP1 EXEC PGM=COPY','Run the program COPY. It copies its input to its output.')
 +'<div>'+row('Input','//SYSIN DD *<br>Good evening, operator.<br>/*','The input is the lines that follow, up to the /*.')+'</div>'
 +'<div>'+row('Output','//SYSOUT DD SYSOUT=*','The output goes to your screen. Change the * to an A, and it goes to the printer.')+'</div></div></div>')
BOX=BOX.replace('*','&#42;')   # or pandoc takes them for italics
# number the figures by section
def figures(text):
    out=[]; 
    for sec in re.split(r'\n(?=## )',text):
        k=re.match(r'## (\d+)',sec); k=k[1] if k else '0'; n=[0]
        def f(m):
            n[0]+=1; no=f'Figure {k}-{n[0]}.'
            if m[0]=='[[DRAWING]]':
                c='A job, with a step inside it, and the input and output inside the step'
                return f'<figure class="draw">{BOX}<figcaption>{no} {c}</figcaption></figure>'
            o=O[m[0]]; c=cap(m[0]); paper=m[0].startswith('[[paper')
            return f'<figure><div class="{"paper" if paper else "crt"}" tabindex="0"><pre>{html.escape(o)}</pre></div><figcaption>{no} {html.escape(c)}</figcaption></figure>'
        out.append(re.sub(r'\[\[[^\]]+\]\]',f,sec))
    return '\n'.join(out)
S=re.sub(r'\[\[do\|[^\]]*\]\]\n\n','',S)   # typed for the screens, but not shown
S2=re.sub(r'```(job|rexx) \S+\n','```\n',S)
pan=lambda t,*a:subprocess.run(['pandoc','-f','markdown-auto_identifiers-smart-implicit_figures',*a],input=t,capture_output=True,text=True,check=True).stdout
fixbar=lambda t:re.sub(r'(?m)^\|.*$',lambda m:m[0].replace(r'\|','\ue000'),t)   # a bar inside a table cell
# the page
body=pan(fixbar(figures(S2)),'-t','html','--wrap=none').replace('\ue000','|')
body=re.sub(r'<colgroup>.*?</colgroup>','',body,flags=re.S)
body=re.sub(r'<pre><code>(.*?)</code></pre>',r'<div class="code" tabindex="0"><pre>\1</pre></div>',body,flags=re.S).replace('<code>','<kbd>').replace('</code>','</kbd>')
body=re.sub(r'<table[^>]*>','<table>',body)
secs=re.split(r'(?=<h2>)',body); out=toc=nav=''
short=['Start','Rules','Explain','DD','Programs','Steps','Failure','REXX','Together','Trouble','Cards','JCL','Summary']
for i,s in enumerate(secs[1:],1):
    t=re.search('<h2>(.*?)</h2>',s)[1].split(' ',1)[1]
    toc+=f'<li><a href="#s{i}"><b>{t}</b><i></i>{i}</a></li>'; nav+=f'<a href="#s{i}">{i} {short[i-1]}</a>'
    out+=f'<section id="s{i}">{s}</section>\n'
open(DOCS/'pjl.html','w').write(f'''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>PICO/OS PJL Guide</title>
<meta name="description" content="A beginner\'s guide to PJL, the job language of PICO/OS, with short jobs and their real output.">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;700&family=Old+Standard+TT:ital,wght@0,400;0,700;1,400&display=swap">
<link rel="stylesheet" href="style.css">
<style>
nav {{ gap: 5px; padding: 12px 0; }}
nav a {{ padding: 4px 8px; font-size: 13px; }}
header {{ grid-template-rows: auto 1fr auto; }}
.logo a {{ color: #fff; text-decoration: none; }}
.title {{ align-self: center; }}
section > p, section > ol, section > ul {{ max-width: 72ch; }}
section > ol, section > ul {{ padding-left: 26px; margin: 0 0 14px; }}
section li {{ padding: 0 0 8px 4px; }}
section li p {{ margin: 0; }}
ol > li::marker {{ font: 700 17px var(--sans); }}
.lead {{ padding-top: 72px; }}
.code {{ width: fit-content; min-width: min(100%, 460px); max-width: 100%; margin: 14px 0 18px; }}
figure {{ margin: 18px 0 28px; }}
figure .crt {{ margin: 0; min-width: min(100%, 460px); }}
.paper {{ border: 2px solid; padding: 20px; overflow-x: auto; width: fit-content; max-width: 100%; }}
.paper pre {{ font-size: 12px; }}
figcaption {{ font-style: italic; margin-top: 10px; }}
.draw {{ max-width: 820px; }}
table {{ width: auto; min-width: min(100%, 560px); max-width: 960px; }}
th {{ font: 700 16px var(--sans); text-align: left; border: 1px solid; padding: 7px 10px; background: #000; color: #fff; }}
td {{ overflow-wrap: break-word; }}
@media (max-width: 520px) {{ td kbd {{ overflow-wrap: anywhere; }} }}
@media (min-width: 821px) and (max-height: 640px) {{ nav a {{ font-size: 11px; padding: 1px 8px; }} nav {{ gap: 3px; }} }}
@media (max-width: 820px) {{ nav {{ gap: 6px; padding: 6px; }} nav a {{ padding: 8px 10px; }} }}
@media print {{ .crt {{ background: #fff; color: #000; border: 1px solid; }} section {{ padding-top: 30px; }} figure, tr, .code {{ break-inside: avoid; }} h2, h3 {{ break-after: avoid; }} }}
</style></head><body>
<script src="menu.js"></script>
<nav aria-label="Sections">{nav}</nav>
<header id="cover"><p class="logo"><a href="index.html">PICO/OS</a></p><p class="file">Systems Reference Library</p>
<div class="title"><h1>PICO/OS PJL Guide</h1><p>Jobs of your own, from the first card</p></div>
<p class="version">{VER}</p></header>
<main><div class="front lead"><div><h2>About this guide</h2>{secs[0]}</div>
<div><h2>Contents</h2><ol class="contents">{toc}</ol></div></div>
{out}</main>
<footer><p>PICO/OS PJL Guide</p><p>{VER}</p><p><a href="index.html">PICO/OS website</a></p><p><a href="#cover">Back to the cover</a></p></footer></body></html>''')
