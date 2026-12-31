"""Make docs/hercules.html from guide.md and shots.json. Needs pandoc.

Usage: python3 manual/hercules/build.py
"""
import html, json, re, subprocess
from pathlib import Path
HERE = Path(__file__).resolve().parent; S = open(HERE/'guide.md').read(); O = json.load(open(HERE/'shots.json')); DOCS = HERE.parent.parent/'docs'
VER = 'Version 1.0'
# The machine: device, number, file on the PC
DEV = [('Console', '0009', 'the Hercules window'), ('Card reader', '000C', 'syscore.deck'), ('Printer', '000E', 'printer.txt'),
       ('Disk', '0120', 'system.disk'), ('Terminal', '0200', 'wc3270'), ('Terminal', '0201', 'a second wc3270')]
row = lambda i, d: (lambda y: f'<path d="M190 {y+22}H250"/><rect x="250" y="{y}" width="200" height="44"/><text x="262" y="{y+28}">{d[0]}</text>'
  f'<text x="438" y="{y+28}" class="m" text-anchor="end">{d[1]}</text><path d="M450 {y+22}H510" stroke-dasharray="4 4"/><text x="520" y="{y+28}" class="m">{d[2]}</text>')(46+i*58)
MACHINE = ('<svg viewBox="0 0 700 400" role="img" aria-label="The processor and memory, connected to six devices, each with its number and the file or window on the PC that plays it">'
  '<text x="20" y="24" class="h">The machine</text><text x="250" y="24" class="h">Device and number</text><text x="520" y="24" class="h">On your PC</text>'
  '<rect x="20" y="46" width="140" height="180"/><text x="90" y="130" text-anchor="middle">Processor</text><text x="90" y="154" text-anchor="middle" class="m">CP00</text>'
  '<rect x="20" y="226" width="140" height="108"/><text x="90" y="276" text-anchor="middle">Memory</text><text x="90" y="300" text-anchor="middle" class="m">16 MB</text>'
  '<path d="M160 190H190M190 68V358"/>' + ''.join(row(i, d) for i, d in enumerate(DEV)) + '</svg>')
SLASH = '<div class="fork"><p><kbd>/list</kbd><span>with a slash</span><b>PICO/OS</b></p><p><kbd>devlist</kbd><span>without a slash</span><b>Hercules</b></p></div>'
DRAW = {'[[DRAWING-MACHINE]]': (MACHINE, 'The machine that Hercules plays for PICO/OS'), '[[DRAWING-SLASH]]': (SLASH, 'The slash decides')}
def figures(text):
    out = []
    for sec in re.split(r'\n(?=## )', text):
        k = re.match(r'## (\d+)', sec); k = k[1] if k else '0'; n = [0]
        def f(m):
            n[0] += 1; no = f'Figure {k}-{n[0]}.'
            if m[0] in DRAW: b, c = DRAW[m[0]]; return f'<figure class="draw">{b}<figcaption>{no} {c}</figcaption></figure>'
            name, c = m[0][2:-2].split('|'); return f'<figure><div class="crt" tabindex="0"><pre>{html.escape(O[name])}</pre></div><figcaption>{no} {html.escape(c)}</figcaption></figure>'
        out.append(re.sub(r'\[\[[^\]]+\]\]', f, sec))
    return '\n'.join(out)
body = subprocess.run(['pandoc', '-f', 'markdown-auto_identifiers-smart-implicit_figures-tex_math_dollars', '-t', 'html', '--wrap=none'], input=figures(S), capture_output=True, text=True, check=True).stdout
body = re.sub(r'<colgroup>.*?</colgroup>', '', body, flags=re.S)
body = re.sub(r'<pre><code>(.*?)</code></pre>', r'<div class="code" tabindex="0"><pre>\1</pre></div>', body, flags=re.S).replace('<code>', '<kbd>').replace('</code>', '</kbd>')
body = re.sub(r'<table[^>]*>', '<table>', body)
secs = re.split(r'(?=<h2>)', body); out = toc = nav = ''
short = ['Machine', 'Start', 'Slash', 'Stop', 'Keys', 'Devices', 'Config', 'Change', 'Cards', 'Command', 'Backup', 'Trouble', 'More']
assert len(short) == len(secs)-1
for i, s in enumerate(secs[1:], 1):
    t = re.search('<h2>(.*?)</h2>', s)[1].split(' ', 1)[1]
    toc += f'<li><a href="#s{i}"><b>{t}</b><i></i>{i}</a></li>'; nav += f'<a href="#s{i}">{i} {short[i-1]}</a>'
    out += f'<section id="s{i}">{s}</section>\n'
open(DOCS/'hercules.html', 'w').write(f'''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>PICO/OS Hercules Guide</title>
<meta name="description" content="A beginner's guide to Hercules, the program that plays the mainframe for PICO/OS. It covers starting and stopping, the configuration file line by line, the commands worth knowing, backups and what to do when something goes wrong, with real screens. It looks like a black and white 1970s computer manual with thumb-index tabs.">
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
figure .crt pre {{ font-size: 13px; }}
figcaption {{ font-style: italic; margin-top: 10px; }}
.draw {{ max-width: 760px; }}
.draw svg {{ display: block; width: 100%; font: 17px var(--sans); }}
.draw rect, .draw path {{ fill: none; stroke: #000; stroke-width: 2; }}
.draw .m {{ font: 700 15px var(--mono); }}
.draw .h {{ font-weight: 700; }}
.fork b {{ font-size: 17px; }}
table {{ width: auto; min-width: min(100%, 560px); max-width: 960px; }}
th {{ font: 700 16px var(--sans); text-align: left; border: 1px solid; padding: 7px 10px; background: #000; color: #fff; }}
td {{ overflow-wrap: break-word; }}
@media (max-width: 520px) {{ td kbd {{ overflow-wrap: anywhere; }} td:first-child {{ min-width: 112px; }} .fork p {{ grid-template-columns: 74px minmax(0, 1fr) 96px; }} }}
@media (min-width: 821px) and (max-height: 640px) {{ nav a {{ font-size: 11px; padding: 1px 8px; }} nav {{ gap: 3px; }} }}
@media (max-width: 820px) {{ nav {{ gap: 6px; padding: 6px; }} nav a {{ padding: 8px 10px; }} }}
@media print {{ .crt {{ background: #fff; color: #000; border: 1px solid; }} section {{ padding-top: 30px; }} figure, tr, .code {{ break-inside: avoid; }} h2, h3 {{ break-after: avoid; }} }}
</style></head><body>
<script src="menu.js"></script>
<nav aria-label="Sections">{nav}</nav>
<header id="cover"><p class="logo"><a href="index.html">PICO/OS</a></p><p class="file">Systems Reference Library</p>
<div class="title"><h1>PICO/OS Hercules Guide</h1><p>The machine under PICO/OS, and how to run it</p></div>
<p class="version">{VER}</p></header>
<main><div class="front lead"><div><h2>About this guide</h2>{secs[0]}</div>
<div><h2>Contents</h2><ol class="contents">{toc}</ol></div></div>
{out}</main>
<footer><p>PICO/OS Hercules Guide</p><p>{VER}</p><p><a href="index.html">PICO/OS website</a></p><p><a href="#cover">Back to the cover</a></p></footer></body></html>''')
