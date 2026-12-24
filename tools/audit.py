#!/usr/bin/env python3
"""Static audit. No dependencies. Every class of bug found so far has a check here."""
import glob, os, re, sys
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); os.chdir(R); bad=[]
def ck(ok,msg): print(('  ok    ' if ok else '  FAIL  ')+msg); ok or bad.append(msg)
S={f:open(f,encoding='utf-8').read() for f in glob.glob('scripts/*.gd')+glob.glob('tests/*.gd')}; A='\n'.join(S.values())
for p in sorted(set(re.findall(r'res://([\w/.-]+\.\w+)',A+open('project.godot').read()+open('main.tscn').read()))): ck(os.path.exists(p),f'file exists: {p}')
for n in ('roxine','trixsey','hat'): ck(os.path.exists(f'art/face_{n}.png'),f'face texture: {n}')
snd=set(re.findall(r'"(\w+)"',re.search(r'for n in \[(.*?)\]',S['scripts/fx.gd']).group(1)))
for n in sorted(snd): ck(os.path.exists(f'sfx/{n}.wav'),f'sound file: {n}')
for n in sorted(set(re.findall(r'Fx\.play\("(\w+)"',A))): ck(n in snd,f'sound registered: {n}')
tr=set(re.findall(r'"(\w+)": -\d',re.search(r'MUSIC := \{(.*?)\}',S['scripts/fx.gd']).group(1)))
for n in sorted(tr): ck(os.path.exists(f'music/{n}.ogg'),f'music file: {n}')
for n in sorted(set(re.findall(r'Fx\.music\("(\w+)"',A))|{'ruins','bells','camp'}): ck(n in tr,f'music registered: {n}')
acts=set(re.findall(r'"(\w+)"',re.search(r'ACTIONS := \[(.*?)\]',S['scripts/pad.gd']).group(1)))
for n in sorted(set(re.findall(r'Pad\.(?:hit|press)\("(\w+)"',A))): ck(n in acts,f'input action defined: {n}')
for n in ('attack','jump','dodge','hook','interact','pause'): ck(f'"{n}": [Vector2' in S['scripts/hud.gd'],f'touch button exists: {n}')
sh=open('web/shell.html').read()
for k in ('$GODOT_CONFIG','$GODOT_URL','$GODOT_THREADS_ENABLED','window.WASM_PARTS = 0; /*PARTS*/','game.js','viewport-fit=cover'): ck(k in sh,f'web page has {k}')
ck('variant/thread_support=false' in open('export_presets.cfg').read(),'web build is single-threaded (needed on iPhone and simple hosting)')
menu=set(re.findall(r'^\t\t"(\w+)":',S['scripts/main.gd'],re.M)); used=set(re.findall(r'\["[A-Z][^\]]*?", "(\w+)"\]',S['scripts/main.gd']))
for n in sorted(used): ck(n in menu,f'menu item does something: {n}')
ck('fling' in S['scripts/hero.gd'],'hook keeps momentum in the air'); ck('func(y0' not in S['scripts/rig.gd'],'mesh helpers take the mesh as an argument (closures capture old values)')
# areas must reach the landing spots of hook jumps, and Rifts must stay clear of main paths
ar={k:(float(x),float(z),float(r)-1.5) for k,x,z,r in re.findall(r'"(\w+)": \["[^"]+", Vector3\((-?[\d.]+), -?[\d.]+, (-?[\d.]+)\), ([\d.]+)\]',S['scripts/level.gd'])}
for k,x,z in (('ledge',-34.5,-9.5),('terrace',0,-61.4),('cloister',48.6,-26.4),('islet',59.6,-26.4)): ck(k in ar and ((ar[k][0]-x)**2+(ar[k][1]-z)**2)**.5<ar[k][2],f'area {k} covers its hook landing')
ck(os.path.exists('LICENSE.txt') and 'All rights reserved' in open('LICENSE.txt').read(),'public repo carries the rights notice')
for f in ('project.godot','web/shell.html','scripts/hud.gd','export_presets.cfg','installer/README.txt','README.md'): ck('Everdine' not in open(f).read() and 'EVERDINE' not in open(f).read(),f'uses the current game name: {f}')
hud=S['scripts/hud.gd']; lv=S['scripts/level.gd']; hero=S['scripts/hero.gd']
ck('gameMusic' in open('web/game.js').read() and 'gameMusic' in S['scripts/fx.gd'],'phone music is streamed by the browser, not decoded mid-game')
ck('music/*' in open('export_presets.cfg').read().split('[preset.1]')[0],'web download leaves out the desktop music files')
ck('Rig.reserve("trixsey"' in lv,'Trixsey decoys are built at load, not mid-fight'); ck('CPUParticles3D.new' not in S['scripts/fx.gd'].split('func burst(')[1],'effects come from a pool'); ck('_proto' in S['scripts/foe.gd'],'enemy models are built once and reused')
ck('func _refresh' in hud and 'line_t += d; queue_redraw' not in hud,'display redraws only on change'); ck('Fx.prime()' in S['scripts/main.gd'],'sounds are prepared at load')
for k in ('glint','glint5','heart','tonic'): ck(f'"{k}":' in S['scripts/loot.gd'].split('func _take')[1],f'loot does something when taken: {k}')
for k in set(re.findall(r'\["(crate|barrel|pot|gold)"',lv)): ck(f'"{k}"' in S['scripts/breakable.gd'],f'breakable has a model: {k}')
ck('add_to_group("swing")' in lv and 'get_nodes_in_group("swing")' in hero,'swing branches are wired to the whip'); ck('.mow(' in hero and 'func mow' in lv,'whip cuts grass')
ck('is_instance_valid(e): continue' in S['tests/bot.gd'],'test player rechecks enemies after waiting')
ck('NOTIFICATION_PREDELETE' not in A.split('# tests')[0],'no model is handed over from a destructor (crashed on Windows)'); ck('func _exit_tree' in S['scripts/g.gd'],'kept models are freed before the engine shuts down')
for u in ('rift_pull','hero_at'): ck(u+'={' in open('project.godot').read(),f'shared shader value declared: {u}')
for f in glob.glob('**/*.bat',recursive=True):
    b=open(f,'rb').read(); ck(b.count(b'\n')==b.count(b'\r\n') and b.count(b'\n')>0,f'CRLF line endings: {f}')
iss=open('installer/TwinsTale.iss').read(); ck(not re.search(r'#define (Ver|Int|Str|Len|Copy|Pos|Date|Time)\b',iss),'installer script avoids built-in Inno names'); ck('README.txt' in iss and '{group}\\Read me' in iss,'installer ships the README with a Start-menu shortcut')
for f in glob.glob('**/*.gd',recursive=True): ck(not re.search(r'^ +\S',open(f).read(),re.M),f'tabs only: {f}')
print(f'\n{len(bad)} problem(s)'); sys.exit(bool(bad))
