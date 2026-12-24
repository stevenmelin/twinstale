shader_type spatial;
render_mode specular_disabled;
// Rolling ground: soft dirt paths, painted grass, banded cliffs. UV.x = path amount, UV.y = 0 ground / 1 cliff
#include "res://shaders/pull.gdshaderinc"
varying vec3 wp; varying vec3 wn;
float h(vec2 p){ p=fract(p*vec2(.1031,.1030)); p+=dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x); }
float n2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; wn=NORMAL; if(rift_pull.w>.001){ vec3 q=suck(wp); VERTEX.y+=q.y-wp.y; } }
void fragment(){
	float a=n2(wp.xz*.38),b=n2(wp.xz*1.7+9.),e=n2(wp.xz*5.5);
	vec3 grass=mix(vec3(.105,.43,.17),vec3(.185,.56,.17),smoothstep(.46,.50,a*.7+b*.3)); grass=mix(grass,vec3(.33,.68,.20),smoothstep(.69,.72,a*.55+b*.45));
	vec3 dirt=mix(vec3(.80,.60,.34),vec3(.70,.49,.27),smoothstep(.50,.54,b*.6+e*.4));
	float p=UV.x+(b-.5)*.34+(e-.5)*.16; vec3 c=mix(grass,vec3(.42,.36,.15),smoothstep(.43,.46,p)); c=mix(c,dirt,smoothstep(.50,.53,p));
	float an=atan(wp.x,wp.z); vec3 rock=mix(vec3(.55,.33,.27),vec3(.42,.24,.24),smoothstep(.48,.53,n2(vec2(an*9.,wp.y*.55)))); rock=mix(rock,vec3(.70,.46,.34),smoothstep(.66,.69,n2(vec2(an*22.,wp.y*.35+4.)))); rock=mix(rock,vec3(.24,.17,.27),smoothstep(-3.,-9.,wp.y-(b-.5)*3.));
	float drip=.55+.45*n2(vec2(an*26.,2.)); c=mix(c,rock,step(drip,UV.y));
	if(rift_pull.w>.001) c=mix(c,vec3(dot(c,vec3(.33)))*vec3(.72,.58,1.),drained(wp)*.85);
	ALBEDO=c;
}
void light(){ float d=dot(NORMAL,LIGHT); DIFFUSE_LIGHT+=LIGHT_COLOR/PI*smoothstep(.10,.18,d)*smoothstep(.35,.6,ATTENUATION); }
