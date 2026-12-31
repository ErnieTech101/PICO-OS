"""Make docs/hardware.html from guide.md, shots.json and draw.py. Needs pandoc.
Usage: python3 manual/hardware/build.py"""
import html,json,re,subprocess
from pathlib import Path
from draw import svg
HERE=Path(__file__).resolve().parent; DOCS=HERE.parent.parent/'docs'
O=json.load(open(HERE/'shots.json')); VER='Version 1.0'
S=open(HERE/'guide.md').read().replace('[[ncards]]',O['ncards']).replace('[[blk]]',O['blk']).replace('/read BLK','/read '+O['blk'])
MACH={'cpu','console','reader','disk','terminal','printer'}
def figures(text):
    out=[]
    for sec in re.split(r'\n(?=## )',text):
        k=re.match(r'## (\d+)',sec); k=k[1] if k else '0'; n=0
        def f(m):
            nonlocal n
            a=m[1].split('|'); kind=a[0]
            if kind=='cnf': return f'<div class="code" tabindex="0"><pre>{html.escape(O["cnf"])}</pre></div>'
            n+=1; cap=f'<figcaption>Figure {k}-{n}. {html.escape(a[2])}</figcaption>'
            if kind=='svg':
                keys=''.join(f'<li>{x.split(" ",1)[1]}</li>' for x in a[3].split(';')) if len(a)>3 else ''
                cls='mach' if a[1] in MACH else 'draw'
                return f'<figure class="{cls} {a[1]}">{svg(a[1])}'+(f'<ol>{keys}</ol>' if keys else '')+cap+'</figure>'
            o=O['paper' if kind=='paper' else a[1]]
            if a[1]=='/read 0' or a[1].startswith('/read'): o='\n'.join(o.split('\n')[:5])
            return f'<figure><div class="{"paper" if kind=="paper" else "crt"}" tabindex="0"><pre>{html.escape(o)}</pre></div>{cap}</figure>'
        out.append(re.sub(r'\[\[([^\]]+)\]\]',f,sec))
    return '\n'.join(out)
body=subprocess.run(['pandoc','-f','markdown-auto_identifiers-smart-implicit_figures-markdown_in_html_blocks','-t','html','--wrap=none'],input=figures(S),capture_output=True,text=True,check=True).stdout
body=re.sub(r'<colgroup>.*?</colgroup>','',body,flags=re.S)
body=re.sub(r'<pre><code>(.*?)</code></pre>',r'<div class="code" tabindex="0"><pre>\1</pre></div>',body,flags=re.S).replace('<code>','<kbd>').replace('</code>','</kbd>')
body=re.sub(r'<table[^>]*>','<div class="scroll"><table>',body).replace('</table>','</table></div>')
body=body.replace('<p><strong>Note:','<p class="note"><strong>Note:')
body=re.sub(r'(<h3>Nobody told me that</h3>\s*<ul>.*?</ul>)',r'<aside>\1</aside>',body,flags=re.S)
secs=re.split(r'(?=<h2>)',body); toc=nav=out=''
short=['Room','Processor','Console','Reader','Disk','Terminal','Printer','IPL','Summary']
for i,s in enumerate(secs[1:],1):
    t=re.search('<h2>(.*?)</h2>',s)[1].split(' ',1)[1]
    toc+=f'<li><a href="#s{i}"><b>{t}</b><i></i>{i}</a></li>'; nav+=f'<a href="#s{i}">{i} {short[i-1]}</a>'
    out+=f'<section id="s{i}">{s}</section>\n'
assert '[[' not in out
open(DOCS/'hardware.html','w').write(f'''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>PICO/OS Hardware Guide</title>
<meta name="description" content="A beginner's guide to the six virtual IBM machines that PICO/OS runs on: the processor, 3215 console, 3505 card reader, 3370 disk, 3270 terminal and 1403 printer. Each has a line drawing, some history, how it works and something to try. Black and white, like an IBM manual of the 1970s.">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;700&family=Old+Standard+TT:ital,wght@0,400;0,700;1,400&display=swap">
<link rel="stylesheet" href="style.css">
<style>
nav {{ gap: 6px; padding: 14px 0; }}
nav a {{ padding: 6px 8px; font-size: 13px; }}
.logo a {{ color: #fff; text-decoration: none; }}
header {{ grid-template-rows: auto auto 1fr auto; }}
.system {{ font-family: Helvetica, Arial, sans-serif; }}
section > p, section > ol, section > ul, aside {{ max-width: 72ch; }}
section > ol, section > ul, aside ul {{ padding-left: 26px; margin: 0 0 14px; }}
section li {{ padding: 0 0 8px 4px; }} section li p {{ margin: 0; }}
ol > li::marker {{ font: 700 17px var(--sans); }}
.lead {{ padding-top: 72px; }}
.code {{ width: fit-content; min-width: min(100%, 460px); max-width: 100%; margin: 14px 0 18px; }}
figure {{ margin: 18px 0 28px; }}
figure .crt {{ margin: 0; min-width: min(100%, 460px); }}
figure svg {{ display: block; width: 100%; height: auto; }}
.draw {{ max-width: 720px; }} .draw.arms {{ max-width: 520px; }} .draw.room {{ max-width: 860px; }}
.mach {{ display: grid; grid-template-columns: minmax(0, 440px) minmax(0, 300px); gap: 0 32px; align-items: center; }}
.mach ol {{ margin: 0; padding-left: 26px; }} .mach li {{ padding: 0 0 8px 4px; }}
.mach figcaption {{ grid-column: 1 / -1; }}
.paper {{ border: 2px solid; padding: 20px; overflow-x: auto; width: fit-content; max-width: 100%; }} .paper pre {{ font-size: 12px; }}
figcaption {{ font-style: italic; margin-top: 10px; }}
aside {{ border: 2px solid; padding: 18px 22px 8px; margin: 32px 0 0; }} aside h3 {{ margin-top: 0; }}
.scroll {{ overflow-x: auto; margin-bottom: 24px; max-width: 860px; }}
table {{ width: auto; min-width: min(100%, 560px); margin: 0; }}
th {{ font: 700 16px var(--sans); text-align: left; border: 1px solid; padding: 7px 10px; background: #000; color: #fff; }}
@media (max-width: 820px) {{ nav {{ gap: 6px; padding: 6px; }} nav a {{ padding: 8px 10px; }} header {{ min-height: 0; }} }}
@media (max-width: 620px) {{ .mach {{ grid-template-columns: minmax(0, 1fr); gap: 12px; }} td, th {{ font-size: 15px; padding: 6px 7px; }} }}
@media print {{ .crt {{ background: #fff; color: #000; border: 1px solid; }} header {{ min-height: 90vh; }} section {{ padding-top: 30px; }} figure, tr, .code, aside {{ break-inside: avoid; }} h2, h3 {{ break-after: avoid; }} }}
</style></head><body>
<script src="menu.js"></script>
<nav aria-label="Sections">{nav}</nav>
<header id="cover"><p class="logo"><a href="index.html">PICO/OS</a></p><p class="file">Systems Reference Library</p>
<div class="title"><h1>PICO/OS Hardware Guide</h1><p>The six IBM machines inside your PC</p></div>
{svg("room").replace("<svg ","<svg class='system' ")}
<p class="version">{VER}</p></header>
<main><div class="front lead"><div><h2>About this guide</h2>{secs[0]}</div>
<div><h2>Contents</h2><ol class="contents">{toc}</ol></div></div>
{out}</main>
<footer><p>PICO/OS Hardware Guide</p><p>{VER}</p><p><a href="index.html">PICO/OS website</a></p><p><a href="#cover">Back to the cover</a></p></footer></body></html>''')
