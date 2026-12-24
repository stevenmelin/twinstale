shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float open : hint_range(0,1) = 1.0;
varying float id;
float h(vec2 p){ p=fract(p*vec2(.1031,.1030)); p+=dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x); }
float n2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ id=COLOR.r*40.; VERTEX.xz*=mix(.25,1.,open); VERTEX.y*=open*(.80+.35*sin(TIME*6.+id*3.)*sin(TIME*2.3+id)); }
void fragment(){
	// licking tongues: a tapering body whose edge is torn upward by rising noise, with loose sparks above
	float y=1.-UV.y; float x=UV.x*2.-1.;
	x+=(n2(vec2(y*1.8-TIME*2.6,id))-.5)*1.5*y+sin(y*5.-TIME*7.+id)*.10*y;
	float tear=n2(vec2(x*3.4+id*7.,y*3.2-TIME*3.6));
	float body=(1.-abs(x)*1.45)*(1.08-y)-tear*(.10+y*1.05); body*=smoothstep(0.,.10,y+.06);
	if(body<.055) discard;
	vec3 c=vec3(.30,.05,.62); c=mix(c,vec3(.60,.18,1.),step(.13,body)); c=mix(c,vec3(.93,.52,1.),step(.30,body)); c=mix(c,vec3(1.,.94,1.),step(.50,body));
	ALBEDO=c;
}
