"""After the Web export: split the engine into pieces under 20 MB and add game.js."""
import glob, os, shutil, sys
d=sys.argv[1]; root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); N=20*1024*1024
b=open(f'{d}/index.wasm','rb').read(); parts=[b[i:i+N] for i in range(0,len(b),N)]
for f in glob.glob(f'{d}/engine*.bin'): os.remove(f)
for i,p in enumerate(parts): open(f'{d}/engine{i}.bin','wb').write(p)
os.remove(f'{d}/index.wasm'); shutil.copy(f'{root}/web/game.js',d)
os.replace(f'{d}/index.pck',f'{d}/game.bin')
h=open(f'{d}/index.html').read(); mark='window.WASM_PARTS = 0; /*PARTS*/'
if mark not in h: sys.exit('index.html is missing the WASM_PARTS marker; check web/shell.html')
open(f'{d}/index.html','w').write(h.replace(mark,f'window.WASM_PARTS = {len(parts)};')); print(f'web build packed: {len(parts)} engine pieces')
