shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// UV centred on 0.5; jagged tear with inky core and pale electric edge
uniform float open : hint_range(0,1) = 1.0;
float h(vec2 p){ p=fract(p*vec2(.1031,.1030)); p+=dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x); }
float n2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){
	vec2 u=(UV-.5)*2.; float a=atan(u.y,u.x);
	float edge=(.50+.42*pow(abs(fract(a*1.1141+.2)-.5)*2.,2.)*(.6+.4*sin(a*2.+1.))+.20*abs(fract(a*2.7056)-.5)*2.*(.6+.4*cos(a*3.))+.03*sin(TIME*2.4+a*4.))*open;
	float r=length(u);
	if(r>edge) discard;
	float n=n2(u*5.+vec2(TIME*.35,-TIME*.25))+.5*n2(u*11.-TIME*.4);
	vec3 c=mix(vec3(.012,.018,.06),vec3(.03,.10,.14),step(.85,n));
	c=mix(c,vec3(.55,.95,.25),smoothstep(edge-.13,edge-.11,r));
	c=mix(c,vec3(1.,1.,.80),smoothstep(edge-.055,edge-.04,r));
	ALBEDO=c;
}
