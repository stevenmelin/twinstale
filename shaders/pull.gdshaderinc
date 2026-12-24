// A Rift drags nearby world into itself: things lean, stretch and twist toward it, and lose their colour.
global uniform vec4 rift_pull;   // xyz = where, w = strength
vec3 suck(vec3 w){
	vec3 d=rift_pull.xyz-w; float r=length(d.xz); float f=rift_pull.w*smoothstep(9.5,1.2,r);
	if(f<.001) return w;
	float up=clamp((w.y-rift_pull.y)*.5,0.,2.2);
	vec2 tw=vec2(-d.z,d.x)/(r+.5);
	w.xz+=(normalize(d.xz+.001)*min(r*.55,1.5)*up*.62+tw*up*.30*sin(TIME*2.+r))*f;
	w.y+=(sin(r*2.6+TIME*7.)*.10*smoothstep(1.2,3.,r)-.10*up)*f;
	return w;
}
float drained(vec3 w){ return rift_pull.w*smoothstep(7.5,3.,length(rift_pull.xz-w.xz)+sin(atan(w.z-rift_pull.z,w.x-rift_pull.x)*7.)*.5)*step(abs(w.y-rift_pull.y),7.); }
