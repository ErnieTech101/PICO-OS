"""Make docs/editor.html from guide.md and screens.json. Needs pandoc.

Usage: python3 manual/editor/build.py

The screens were captured from PICO/OS 1.0. A line such as [[three|bc|Caption]]
in guide.md puts one of them there.
"""
import html,json,re,subprocess
from pathlib import Path
HERE=Path(__file__).resolve().parent; DOCS=HERE.parent.parent/'docs'
F=json.load(open(HERE/'screens.json')); S=open(HERE/'guide.md').read()
def crop(n,m):
    s=[x[1:] for x in F[n]['s']]
    e=next((i for i,x in enumerate(s) if 'End of text' in x),None)
    top=next((i for i,x in enumerate(s) if 'Top of text' in x),None)
    if m[0]=='b':
        o=s[top:e+1]
        if 'm' in m: o=[s[1]]+o
        if 'c' in m: o+=['','>']
    else:
        body=[x for x in s[2:22] if x]
        k=max(i for i,x in enumerate(body) if x.startswith('> edit')) if n!='saved' else 3
        o=body[k:]
    return '\n'.join(o)
def figs():
    n=[0]
    def f(m):
        n[0]+=1+(n[0]==2); name,mode,cap=m.group(1).split('|'); c=crop(name,mode)
        pre=html.escape(c)
        return f'<figure><div class="crt" tabindex="0"><pre>{pre}</pre></div><figcaption>Figure 3-{n[0]}. {cap}</figcaption></figure>'
    return f
rx=r'\[\[(\w+\|\w+\|[^\]]+)\]\]'
def svg():
    ink='var(--cds-text-primary)'
    T=[]
    def t(id,x,y,s,a=''): T.append(f"<text data-claude-text-id='{id}' x='{x}' y='{y}' {a}fill='{ink}'>{s}</text>")
    t('title',24,26,'The parts of the editor screen',"fontSize='15' fontWeight='600' ")
    R={'A':72,'B':92,'C':152,'D':172,'E':262,'F':284}
    m="fontFamily='monospace' fontSize='12' "
    t('file-name',44,72,'EDIT DAVE.CAMPING.TEXT',m); t('line-count',390,72,'Line 1 of 3',m); t('col',586,72,'Col 1',m)
    t('top-stars',37,112,'******',m); t('top-of-text',88,112,'********** Top of text **********',m)
    for i,w in enumerate(['Tent','Sleeping bags','Lantern']):
        t(f'n{i+1}',73,132+20*i,str(i+1),m); t(f'line-{i+1}',88,132+20*i,w,m)
    t('end-stars',37,192,'******',m); t('end-of-text',88,192,'********** End of text **********',m)
    t('prompt',37,262,'&gt;',m); t('keys',37,284,'PF1 Help  PF3 Save+end  PF5 Find  PF6 Change  PF7 Up  PF8 Down  PF12 Jump',m+"")
    L=f"<g data-claude-anchor='frame' fill='none' stroke='{ink}'><rect x='24' y='46' width='630' height='254' rx='10' strokeWidth='2'/><path d='M37 88H640' strokeWidth='1'/><rect x='34' y='120' width='48' height='58' strokeWidth='1' strokeDasharray='3 3'/><rect x='85' y='120' width='540' height='58' strokeWidth='1' strokeDasharray='3 3'/></g>"
    lead={'A':(68,628),'B':(88,640),'C':(149,0),'D':(149,625),'E':(258,52),'F':(280,590)}
    G=[]
    ys={'A':68,'B':98,'D':149,'E':248,'F':280}
    for k,(y,x) in lead.items():
        if k=='C': continue
        G.append(f"<path d='M{x} {y}H670L684 {ys[k]}H700' fill='none' stroke='{ink}' strokeWidth='1'/>")
    G.append(f"<path d='M82 176H84V218H700' fill='none' stroke='{ink}' strokeWidth='1'/>"); ys['C']=218
    B=''.join(f"<rect x='700' y='{y-12}' width='24' height='24' fill='{ink}'/><text data-claude-text-id='mark-{k.lower()}' x='712' y='{y+5}' textAnchor='middle' fontSize='14' fontWeight='600' fill='var(--cds-on-primary)'>{dict(C='D',D='C').get(k,k)}</text>" for k,y in ys.items())
    return "<svg viewBox='0 0 760 318' role='img' aria-label='The parts of the editor screen'>"+T[0]+L+''.join(G)+''.join(T[1:])+B+'</svg>'
V=svg()
v=V
for a,b in{'fontSize':'font-size','fontWeight':'font-weight','fontFamily':'font-family','strokeWidth':'stroke-width','strokeDasharray':'stroke-dasharray','textAnchor':'text-anchor','var(--cds-text-primary)':'#000','var(--cds-on-primary)':'#fff'}.items(): v=v.replace(a,b)
v=re.sub(r" data-claude-[\w-]+='[^']*'",'',v)
H=re.sub(rx,figs(),S).replace('[[DRAWING]]',f'<figure class="draw">{v}<figcaption>Figure 3-3. The editor, with a list of three lines</figcaption></figure>')
body=subprocess.run(['pandoc','-f','markdown-auto_identifiers','-t','html','--wrap=none'],input=H,capture_output=True,text=True,check=True).stdout
body=re.sub(r'<colgroup>.*?</colgroup>','',body,flags=re.S).replace('<code>','<kbd>').replace('</code>','</kbd>')
body=re.sub(r'<table[^>]*>','<table>',body)
body=re.sub(r'(<figure>(?:(?!</figure>).)*</figure>)\s*(<figure>(?:(?!</figure>).)*</figure>)',r'<div class="two">\1\2</div>',body,flags=re.S)
secs=re.split(r'(?=<h2>)',body); out=''; toc=''; nav=''
short=['Start','Screen','Change','Lines','Move','Find','Save','Trouble','Tips','Reference']
for i,s in enumerate(secs[1:],1):
    t=re.search('<h2>(.*?)</h2>',s).group(1); tt=t.split(' ',1)[1]
    toc+=f'<li><a href="#s{i}"><b>{tt}</b><i></i>3.{i}</a></li>'; nav+=f'<a href="#s{i}">3.{i} {short[i-1]}</a>'
    out+=f'<section id="s{i}">{s}</section>\n'
page=f'''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>PICO/OS User's Guide: The Editor</title>
<meta name="description" content="How to write, change, move, find and save text in the full-screen editor of PICO/OS, with real screens and a quick reference.">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;700&family=Old+Standard+TT:ital,wght@0,400;0,700;1,400&display=swap">
<link rel="stylesheet" href="style.css">
<style>
nav {{ gap: 8px; padding: 16px 0; }}
header {{ grid-template-rows: auto 1fr auto; }}
.logo a {{ color: #fff; text-decoration: none; }}
.title {{ align-self: center; }}
section > p, section > ol, section > ul {{ max-width: 72ch; }}
section > ol, section > ul {{ padding-left: 26px; margin: 0 0 14px; }}
section li {{ padding: 0 0 8px 4px; }}
section li p {{ margin: 0; }}
ol > li::marker {{ font: 700 17px var(--sans); }}
.lead {{ padding-top: 72px; }}
figure {{ margin: 18px 0 28px; }}
figure .crt {{ margin: 0; }}
.two figure {{ margin: 18px 0 28px; }}
.two {{ gap: 0 32px; }}
figcaption {{ font-style: italic; margin-top: 10px; }}
.draw svg {{ display: block; width: 100%; max-width: 860px; }}
.draw {{ overflow-x: auto; }}
table {{ width: auto; min-width: min(100%, 560px); }}
th {{ font: 700 16px var(--sans); text-align: left; border: 1px solid; padding: 7px 10px; background: #000; color: #fff; }}
td:first-child {{ min-width: 7em; }}
@media print {{ .crt {{ background: #fff; color: #000; border: 1px solid; }} section {{ padding-top: 30px; }} figure, tr {{ break-inside: avoid; }} h2, h3 {{ break-after: avoid; }} }}
</style></head><body>
<script src="menu.js"></script>
<nav aria-label="Sections">{nav}</nav>
<header id="cover"><p class="logo"><a href="index.html">PICO/OS</a></p><p class="file">Systems Reference Library</p>
<div class="title"><h1>PICO/OS User&rsquo;s Guide</h1><p>Chapter 3. The Editor</p></div>
<p class="version">Version 1.0</p></header>
<main><div class="front lead"><div><h2>Chapter 3. The Editor</h2>{secs[0]}</div>
<div><h2>Contents</h2><ol class="contents">{toc}</ol></div></div>
{out}</main>
<footer><p>PICO/OS User&rsquo;s Guide</p><p>Chapter 3. The Editor</p><p><a href="index.html">PICO/OS website</a></p><p><a href="#cover">Back to the cover</a></p></footer></body></html>'''
open(DOCS/'editor.html','w').write(page)
