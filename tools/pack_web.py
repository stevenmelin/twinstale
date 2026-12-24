"""After the Web export: split the engine into pieces under 20 MB and add game.js."""
import glob, os, shutil, sys
d=sys.argv[1]; root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); N=20*1024*1024
b=open(f'{d}/index.wasm','rb').read(); parts=[b[i:i+N] for i in range(0,len(b),N)]
for f in glob.glob(f'{d}/engine*.bin'): os.remove(f)
for i,p in enumerate(parts): open(f'{d}/engine{i}.bin','wb').write(p)
os.remove(f'{d}/index.wasm'); 
# music as MP3, wrapped with its own ends on both sides so loops have no gap
import json, subprocess
os.makedirs(f'{d}/music',exist_ok=True); lens={}
for f in sorted(glob.glob(f'{root}/music/*.ogg')):
    n=os.path.basename(f)[:-4]; L=float(subprocess.run(['ffprobe','-v','error','-show_entries','stream=duration','-of','csv=p=0',f],capture_output=True,text=True,check=True).stdout.split()[0]); lens[n]=round(L,5)
    flt=f'[0:a]atrim={L-0.25:.5f}:{L:.5f},asetpts=PTS-STARTPTS[a];[1:a]anull[b];[2:a]atrim=0:0.5,asetpts=PTS-STARTPTS[c];[a][b][c]concat=n=3:v=0:a=1[o]'
    c=['ffmpeg','-v','error','-y','-i',f,'-i',f,'-i',f,'-filter_complex',flt,'-map','[o]'] if n!='victory' else ['ffmpeg','-v','error','-y','-i',f]
    subprocess.run(c+['-ar','44100','-b:a','128k',f'{d}/music/{n}.mp3'],check=True)
js=open(f'{root}/web/game.js').read()
if '/*LENGTHS*/{}' not in js: sys.exit('web/game.js lost its music length marker')
open(f'{d}/game.js','w').write(js.replace('/*LENGTHS*/{}',json.dumps(lens)))
os.replace(f'{d}/index.pck',f'{d}/game.bin')
h=open(f'{d}/index.html').read(); mark='window.WASM_PARTS = 0; /*PARTS*/'
if mark not in h: sys.exit('index.html is missing the WASM_PARTS marker; check web/shell.html')
open(f'{d}/index.html','w').write(h.replace(mark,f'window.WASM_PARTS = {len(parts)};')); print(f'web build packed: {len(parts)} engine pieces')
