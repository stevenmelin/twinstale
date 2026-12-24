"""Draws the face textures and icon, and synthesises every sound effect. Needs numpy + cairocffi."""
import math, os, wave
import numpy as np, cairocffi as C
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
SR=22050
def save(name,x,peak=.8):
    x=np.asarray(x); x=x/(np.abs(x).max()+1e-9)*peak
    n=min(200,len(x)); x[-n:]*=np.linspace(1,0,n)
    with wave.open(f'{R}/sfx/{name}.wav','wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
rng=np.random.default_rng(4)
T=lambda s:np.arange(int(SR*s))/SR
def noise(s): return rng.normal(size=int(SR*s))
def lp(x,f):
    a=1-np.exp(-2*np.pi*np.broadcast_to(f,x.shape)/SR); y=np.empty_like(x); s=0.
    for i in range(len(x)): s+=a[i]*(x[i]-s); y[i]=s
    return y
def bp(x,lo,hi): return lp(x,hi)-lp(x,lo)
def tone(f,t): return np.sin(2*np.pi*np.cumsum(np.broadcast_to(f,t.shape))/SR)
def bell(f,s):
    t=T(s); return sum(a*np.sin(2*np.pi*f*r*t)*np.exp(-t*d) for r,a,d in [(1,1,2.2),(2.01,.6,3),(2.76,.45,4.5),(5.4,.25,8),(.5,.5,1.8)])
def seq(notes,step,s,d=6,k=3):
    out=np.zeros(int(SR*(step*len(notes)+s)))
    for i,f in enumerate(notes):
        t=T(s); a=int(SR*step*i); v=(np.sin(2*np.pi*f*t)+.3*np.sin(2*np.pi*f*k*t))*np.exp(-t*d)*np.minimum(1,t*200); out[a:a+len(v)]+=v
    return out
def sounds():
    for i,f in enumerate((523.25,659.25,783.99)): save(f'bell{i}',bell(f,1.8),.7)
    save('wrong',seq([220,196],.14,.35,9),.6)
    n=int(SR*6); f=np.fft.rfftfreq(n,1/SR); S=np.exp(2j*np.pi*rng.random(len(f)))*np.where(f>40,1/np.maximum(f,40),0)*np.exp(-f/900)
    x=np.fft.irfft(S,n); tt=np.arange(n)/n; x=x/x.std()*(.6+.4*np.sin(2*np.pi*tt)*np.sin(4*np.pi*tt+1)); x/=np.abs(x).max()
    with wave.open(f'{R}/sfx/wind.wav','wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*.35*32767).astype('<i2').tobytes())
def rgb(h): return tuple(int(h[i:i+2],16)/255 for i in(0,2,4))
def face(name,iris,dark,brow,style):
    s=C.ImageSurface(C.FORMAT_ARGB32,512,512); c=C.Context(s); c.set_line_cap(1); c.set_line_join(1)
    def ell(x,y,a,b,col,al=1): c.save(); c.translate(x,y); c.scale(a,b); c.arc(0,0,1,0,7); c.restore(); c.set_source_rgba(*rgb(col),al); c.fill()
    for sd in(-1,1):
        c.save(); c.translate(256,0); c.scale(sd,1)
        if style=='tricky' and sd==-1:   # playful wink
            c.set_source_rgb(*rgb(dark)); c.set_line_width(15); c.move_to(62,282); c.curve_to(90,248,130,248,160,284); c.stroke()
        else:
            c.save(); c.translate(110,266); c.scale(50,64); c.arc(0,0,1,0,7); c.restore(); c.set_source_rgb(1,.99,.96); c.fill_preserve(); c.save(); c.clip()
            ell(106,274,37,56,iris); ell(106,256,37,40,dark,.55); ell(106,280,17,26,dark); ell(106,312,22,14,'ffffff',.35); c.restore(); c.new_path()
            ell(106-15*sd,250,12,15,'ffffff'); ell(106+13*sd,298,6,7,'ffffff')
            c.set_source_rgb(*rgb(dark)); c.set_line_width(15); c.move_to(56,252); c.curve_to(76,196,136,192,168,240); c.stroke()
            c.set_line_width(9); c.move_to(166,238); c.line_to(180,226); c.stroke()
            c.set_line_width(5); c.move_to(80,330); c.curve_to(100,338,122,337,142,322); c.stroke()
        c.set_source_rgb(*rgb(brow)); c.set_line_width(13)
        if style=='tricky': c.move_to(64,164); c.curve_to(96,142,132,144,160,162)
        else: c.set_line_width(12); c.move_to(170,176); c.curve_to(136,166,96,172,58,200)
        c.stroke(); ell(152,344,30,13,'f0806a',.30); c.restore()
    c.set_source_rgba(*rgb(dark),.55); c.set_line_width(5); c.move_to(258,338); c.line_to(250,352); c.stroke()
    if style=='brave':   # blush strokes, as pencilled
        c.set_source_rgba(*rgb('c9543f'),.75); c.set_line_width(4)
        for sd in(-1,1):
            for i in range(3): c.move_to(256+sd*(122+i*13),346); c.line_to(256+sd*(116+i*13),362); c.stroke()
    c.set_source_rgb(*rgb(dark)); c.set_line_width(8)
    if style=='tricky':
        c.move_to(212,396); c.curve_to(222,420,248,420,256,398); c.curve_to(264,420,290,420,300,396); c.stroke()
        c.set_source_rgb(1,1,1); c.move_to(262,410); c.line_to(276,412); c.line_to(271,430); c.close_path(); c.fill()
    else: c.move_to(222,404); c.curve_to(246,414,282,408,306,384); c.stroke(); c.set_line_width(5); c.move_to(304,378); c.curve_to(312,382,314,390,310,396); c.stroke()
    s.write_to_png(f'{R}/art/face_{name}.png')
def hatface():
    s=C.ImageSurface(C.FORMAT_ARGB32,256,256); c=C.Context(s); c.set_line_cap(1); c.set_source_rgb(.10,.07,.16)
    for x in(80,176): c.save(); c.translate(x,112); c.scale(17,25); c.arc(0,0,1,0,7); c.restore(); c.fill()
    c.set_line_width(9); c.move_to(98,164); c.curve_to(106,182,122,182,128,166); c.curve_to(134,182,150,182,158,164); c.stroke(); s.write_to_png(f'{R}/art/face_hat.png')
def leaf():
    # one painted leaf cluster, used on every tree
    s=C.ImageSurface(C.FORMAT_ARGB32,256,256); c=C.Context(s); r=np.random.default_rng(3)
    for k in range(58):
        a=r.uniform(0,7); d=94*np.sqrt(r.uniform()); x,y=128+d*math.cos(a),128+d*math.sin(a); c.save(); c.translate(x,y); c.rotate(a+r.uniform(-.7,.7)); v=.80+.20*r.uniform()
        L=30; c.move_to(-L*.6,0); c.curve_to(-L*.1,-L*.5,L*.5,-L*.4,L,0); c.curve_to(L*.5,L*.4,-L*.1,L*.5,-L*.6,0); c.set_source_rgb(v,v,v); c.fill(); c.restore()
    s.write_to_png(f'{R}/art/leaf.png')
def icon():
    s=C.ImageSurface(C.FORMAT_ARGB32,512,512); c=C.Context(s); g=C.LinearGradient(0,0,0,512); g.add_color_stop_rgb(0,.10,.42,.66); g.add_color_stop_rgb(1,.74,.92,.84); c.set_source(g); c.rectangle(0,0,512,512); c.fill()
    c.set_source_rgb(.16,.17,.30); c.move_to(70,512); 
    for x,y in((70,300),(130,250),(170,250),(170,190),(342,190),(342,250),(390,250),(442,320),(442,512)): c.line_to(x,y)
    c.fill(); c.set_source_rgb(.98,.90,.66); c.arc(256,330,86,math.pi,0); c.line_to(342,512); c.line_to(170,512); c.fill()
    c.set_source_rgb(.72,.96,.30); c.move_to(256,60)
    for x,y in((290,180),(268,190),(306,330),(262,322),(280,450),(232,300),(256,300),(222,180),(248,178)): c.line_to(x,y)
    c.fill(); s.write_to_png(f'{R}/art/icon.png')
if __name__=='__main__':
    sounds(); leaf(); face('roxine','3fa38c','2a1a24','5a2826','brave'); face('trixsey','c0509a','2c1638','8a7fa8','tricky'); hatface(); icon(); print('assets written')
