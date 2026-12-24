shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A purple puddle with wandering, wavy edges and light sinking into its middle
uniform float open : hint_range(0,1) = 1.0;
float h(vec2 p){ p=fract(p*vec2(.1031,.1030)); p+=dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x); }
float n2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){
	vec2 u=(UV-.5)*2.; float a=atan(u.y,u.x); float r=length(u);
	float edge=(.80+.075*sin(a*3.+TIME*.6)+.055*sin(a*5.-TIME*.9+1.)+.03*sin(a*9.+TIME*1.7))*open;
	if(r>edge) discard;
	float k=r/edge; float sw=a*2.+log(k+.05)*3.2+TIME*1.6;
	float bands=step(.55,fract(sw/6.2831*2.+n2(u*4.+TIME*.2)*.35));
	vec3 c=mix(vec3(.055,.008,.13),vec3(.20,.035,.42),smoothstep(.10,.75,k));
	c=mix(c,vec3(.36,.09,.72),bands*smoothstep(.18,.5,k)*.75);
	c=mix(c,vec3(.72,.30,1.),step(.88,k)); c=mix(c,vec3(.05,.01,.10),step(.965,k));
	ALBEDO=c;
}
