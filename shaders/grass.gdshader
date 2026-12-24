shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "res://shaders/pull.gdshaderinc"
global uniform vec3 hero_at;
varying float k; varying float v;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; k=clamp(VERTEX.y/.45,0.,1.); v=INSTANCE_CUSTOM.x;
	float s=sin(TIME*1.8+w.x*.6+w.z*.4)*.10*k*k; vec3 off=vec3(s,0.,s*.6);
	vec2 d=w.xz-hero_at.xz; float p=smoothstep(.9,.2,length(d))*step(abs(w.y-hero_at.y),1.); off.xz+=normalize(d+.001)*p*.35*k; off.y-=p*.2*k; if(rift_pull.w>.001) off+=(suck(w+vec3(0.,k,0.))-w-vec3(0.,k,0.))*k;
	VERTEX+=(inverse(MODEL_MATRIX)*vec4(off,0.)).xyz; NORMAL=vec3(0.,1.,0.);
}
void fragment(){ NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz); ALBEDO=mix(COLOR.rgb,COLOR.rgb*1.55+vec3(.03,.04,0.),step(.55,k)); }
void light(){ DIFFUSE_LIGHT+=LIGHT_COLOR/PI*smoothstep(.35,.6,ATTENUATION); }
