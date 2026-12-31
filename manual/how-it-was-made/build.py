"""Make docs/made.html from guide.md, shots.json and draw.py. Needs pandoc.
Usage: python3 manual/how-it-was-made/build.py   (examples.py makes the screens in shots.json)"""
import html,json,re,subprocess
from pathlib import Path
from draw import svg,GROW,FILES
HERE=Path(__file__).resolve().parent; DOCS=HERE.parent.parent/'docs'
O=json.load(open(HERE/'shots.json')); VER='Version 1.1'; NAME='How PICO/OS Was Made'
S=open(HERE/'guide.md').read()
rows='\n'.join(f'| {"Milestone "+m if m.isdigit() else "Version "+m} | {int(l):,} | {c} |' for m,l,c in GROW)
S=S.replace('[[table]]','| | Lines of source | Cards in the deck |\n| --- | --- | --- |\n'+rows)
S=S.replace('[[files]]','| File | First block | Blocks | Bytes | What it is |\n| --- | --- | --- | --- | --- |\n'+'\n'.join(f'| {f["name"]} | {f["start"]} | {f["blocks"]} | {f["bytes"]:,} | {f["kind"]} |' for f in FILES))
def figures(text):
    out=[]
    for sec in re.split(r'\n(?=## )',text):
        k=re.match(r'## (\d+)',sec); k=k[1] if k else '0'; n=0
        def f(m):
            nonlocal n
            kind,a,cap=m[1].split('|'); n+=1; cap=f'<figcaption>Figure {k}-{n}. {html.escape(cap)}</figcaption>'
            if kind=='svg': return f'<figure class="draw {a}"><div class="pan" tabindex="0">{svg(a)}</div>{cap}</figure>'
            return f'<figure><div class="crt" tabindex="0"><pre>{html.escape(O[a])}</pre></div>{cap}</figure>'
        out.append(re.sub(r'\[\[([^\]]+)\]\]',f,sec))
    return '\n'.join(out)
body=subprocess.run(['pandoc','-f','markdown-auto_identifiers-smart-implicit_figures-markdown_in_html_blocks','-t','html','--wrap=none'],input=figures(S),capture_output=True,text=True,check=True).stdout
body=re.sub(r'<colgroup>.*?</colgroup>','',body,flags=re.S)
body=re.sub(r'<pre><code>(.*?)</code></pre>',r'<div class="code" tabindex="0"><pre>\1</pre></div>',body,flags=re.S).replace('<code>','<kbd>').replace('</code>','</kbd>')
body=re.sub(r'<table[^>]*>','<div class="scroll"><table>',body).replace('</table>','</table></div>')
body=re.sub(r'<thead>\s*<tr[^>]*>(\s*<th[^>]*></th>)+\s*</tr>\s*</thead>','',body)
secs=re.split(r'(?=<h2>)',body); toc=nav=out=''
short=['Evening','Loop','Days','Deck','Inside','Pieces','Disk','Claude','ErnieTech','Mistakes','Left out','Public','Advice','Look']
for i,s in enumerate(secs[1:],1):
    t=re.search('<h2>(.*?)</h2>',s)[1]; no=str(i) if t[0].isdigit() else ''; t=t.split(' ',1)[1] if no else t
    toc+=f'<li><a href="#s{i}"><b>{t}</b><i></i>{no or "A"}</a></li>'; nav+=f'<a href="#s{i}">{no or "A"} {short[i-1]}</a>'
    out+=f'<section id="s{i}">{s}</section>\n'
assert '[[' not in out and len(secs)==15
open(DOCS/'made.html','w').write(f'''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{NAME}</title>
<meta name="description" content="The making of PICO/OS, a small mainframe operating system written in ESA/390 assembler in seven days by a person and an AI. A technical book: how requests became code, the parts of the system, a block-by-block map of the system disk with drawings, testing, and mistakes. Black and white, like an IBM manual of the 1970s.">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;700&family=Old+Standard+TT:ital,wght@0,400;0,700;1,400&display=swap">
<link rel="stylesheet" href="style.css">
<style>
.logo a {{ color: #fff; text-decoration: none; }}
nav {{ gap: 4px; padding: 10px 0; }}
nav a {{ padding: 4px 8px; font-size: 13px; }}
header {{ grid-template-rows: auto auto 1fr auto; }}
.system {{ font-family: Helvetica, Arial, sans-serif; }}
section > p, section > ol, section > ul {{ max-width: 72ch; }}
section > ol, section > ul {{ padding-left: 26px; margin: 0 0 14px; }}
section li {{ padding: 0 0 8px 4px; }} section li p {{ margin: 0; }}
ol > li::marker {{ font: 700 17px var(--sans); }}
.lead {{ padding-top: 72px; }}
.code {{ width: fit-content; min-width: min(100%, 460px); max-width: 100%; margin: 14px 0 18px; }}
.code pre {{ font-size: 14px; }}
figure {{ margin: 18px 0 28px; }}
figure .crt {{ margin: 0; min-width: min(100%, 460px); }}
figure svg {{ display: block; width: 100%; height: auto; }}
.pan {{ overflow-x: auto; }}
.draw {{ max-width: 740px; }} .draw.disk {{ max-width: 960px; }}
figcaption {{ font-style: italic; margin-top: 10px; }}
.scroll {{ overflow-x: auto; margin-bottom: 24px; max-width: 860px; }}
table {{ width: auto; min-width: min(100%, 560px); margin: 0; }}
th {{ font: 700 16px var(--sans); text-align: left; border: 1px solid; padding: 7px 10px; background: #000; color: #fff; }}
@media (max-width: 820px) {{ nav {{ gap: 6px; padding: 6px; }} nav a {{ padding: 12px 10px; }} header {{ min-height: 0; }} }}
@media (max-width: 620px) {{ .pan svg {{ min-width: 600px; }} .disk .pan svg {{ min-width: 780px; }} .code pre {{ font-size: 13px; }} td, th {{ font-size: 15px; padding: 6px 7px; }} }}
@media print {{ .crt {{ background: #fff; color: #000; border: 1px solid; }} header {{ min-height: 90vh; }} section {{ padding-top: 30px; }} figure, tr, .code {{ break-inside: avoid; }} h2, h3 {{ break-after: avoid; }} }}
</style></head><body>
<script src="menu.js"></script>
<nav aria-label="Chapters">{nav}</nav>
<header id="cover"><p class="logo"><a href="index.html">PICO/OS</a></p><p class="file">Systems Reference Library</p>
<div class="title"><h1>{NAME}</h1><p>From one question to a mainframe operating system, in seven days</p></div>
{svg("cover").replace("<svg ","<svg class='system' ")}
<p class="version">{VER}</p></header>
<main><div class="front lead"><div><h2>About this book</h2>{secs[0]}</div>
<div><h2>Contents</h2><ol class="contents">{toc}</ol></div></div>
{out}</main>
<footer><p>{NAME}</p><p>{VER}. ErnieTech and Claude Opus 5.6</p><p><a href="index.html">PICO/OS website</a></p><p><a href="#cover">Back to the cover</a></p></footer></body></html>''')
