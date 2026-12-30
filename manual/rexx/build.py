"""Make docs/rexx.html from guide.md and shots.json. Needs pandoc.

Usage: python3 manual/rexx/build.py
"""
import html,json,re,subprocess
from pathlib import Path
HERE=Path(__file__).resolve().parent; DOCS=HERE.parent.parent/'docs'
S=open(HERE/'guide.md').read(); O=json.load(open(HERE/'shots.json')); VER='Version 1.0'
cap=lambda m:m.split('|')[-1].rstrip(']').strip()
M='font-family="IBM Plex Mono,Consolas,monospace" font-size="17" font-weight="700"'; T='font-family="Helvetica,Arial,sans-serif" font-size="16"'
L=["/* HI: says hello */","SAY 'What is your name?'","PULL name","SAY 'Hello,' name"]; W=10.2; Y=[70,112,154,196]
g='<rect x="20" y="30" width="370" height="196" fill="none" stroke="#000" stroke-width="2"/>'
for l,y in zip(L,Y): g+=f'<text x="40" y="{y}" textLength="{len(l)*W:.0f}" {M} xml:space="preserve">{html.escape(l)}</text>'
def call(x1,x2,y,label,ly):   # a bracket under the words, and a line to the label
    a,b=40+x1*W,40+x2*W; m=(a+b)/2
    return f'<path d="M{a:.0f} {y+5}v6H{b:.0f}v-6M{m:.0f} {y+11}V{ly}H470" fill="none" stroke="#000"/><text x="480" y="{ly+5}" {T} font-weight="700">{label}</text>'
g+=call(0,20,70,'Comment',89)+call(4,24,112,'Text',131)+call(0,4,154,'Instruction',173)+call(13,17,196,'Variable',215)
SVG=f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 246" role="img" aria-label="The parts of the program HI: a comment, a text, an instruction and a variable"><rect width="600" height="246" fill="#fff"/>{g}</svg>'
# number the figures by section
def figures(text):
    out=[]; 
    for sec in re.split(r'\n(?=## )',text):
        k=re.match(r'## (\d+)',sec); k=k[1] if k else '0'; n=[0]
        def f(m):
            n[0]+=1; no=f'Figure {k}-{n[0]}.'
            if m[0]=='[[DRAWING]]':
                c='The parts of the program'
                return f'<figure class="draw">{SVG}<figcaption>{no} {c}</figcaption></figure>'
            o=O[m[0]]; c=cap(m[0]); paper=m[0].startswith('[[paper')
            return f'<figure><div class="{"paper" if paper else "crt"}" tabindex="0"><pre>{html.escape(o)}</pre></div><figcaption>{no} {html.escape(c)}</figcaption></figure>'
        out.append(re.sub(r'\[\[[^\]]+\]\]',f,sec))
    return '\n'.join(out)
S2=re.sub(r'```(rexx|text) \S+\n','```\n',S)
pan=lambda t,*a:subprocess.run(['pandoc','-f','markdown-auto_identifiers-smart-implicit_figures',*a],input=t,capture_output=True,text=True,check=True).stdout
fixbar=lambda t:re.sub(r'(?m)^\|.*$',lambda m:m[0].replace(r'\|','\ue000'),t)   # a bar inside a table cell
# the page
body=pan(fixbar(figures(S2)),'-t','html','--wrap=none').replace('\ue000','|')
body=re.sub(r'<colgroup>.*?</colgroup>','',body,flags=re.S)
body=re.sub(r'<pre><code>(.*?)</code></pre>',r'<div class="code" tabindex="0"><pre>\1</pre></div>',body,flags=re.S).replace('<code>','<kbd>').replace('</code>','</kbd>')
body=re.sub(r'<table[^>]*>','<table>',body)
secs=re.split(r'(?=<h2>)',body); out=toc=nav=''
short=['Start','Talk','Remember','Calculate','Decide','Repeat','Lists','Text','Parts','Command','Trouble','Quiz','Compare','Summary']
for i,s in enumerate(secs[1:],1):
    t=re.search('<h2>(.*?)</h2>',s)[1].split(' ',1)[1]
    toc+=f'<li><a href="#s{i}"><b>{t}</b><i></i>{i}</a></li>'; nav+=f'<a href="#s{i}">{i} {short[i-1]}</a>'
    out+=f'<section id="s{i}">{s}</section>\n'
open(DOCS/'rexx.html','w').write(f'''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>PICO/OS REXX Guide</title>
<meta name="description" content="A beginner\'s guide to REXX, the programming language of PICO/OS, with short programs and their real output.">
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
.draw svg {{ display: block; width: 100%; max-width: 680px; }}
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
<div class="title"><h1>PICO/OS REXX Guide</h1><p>Programs of your own, from the first line</p></div>
<p class="version">{VER}</p></header>
<main><div class="front lead"><div><h2>About this guide</h2>{secs[0]}</div>
<div><h2>Contents</h2><ol class="contents">{toc}</ol></div></div>
{out}</main>
<footer><p>PICO/OS REXX Guide</p><p>{VER}</p><p><a href="index.html">PICO/OS website</a></p><p><a href="#cover">Back to the cover</a></p></footer></body></html>''')
