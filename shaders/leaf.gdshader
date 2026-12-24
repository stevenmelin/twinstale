shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Leaf-cluster cards shaded as if each tree crown were one round, painted form
#include "res://shaders/pull.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying vec3 cn; varying float up;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; w.xz+=vec2(sin(TIME*1.3+w.x*.7+w.y),cos(TIME*1.1+w.z*.7))*.05*UV2.x; if(rift_pull.w>.001) w=suck(w);
	VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.)).xyz; cn=normalize(NORMAL); up=cn.y;
}
void fragment(){
	vec4 t=texture(tex,UV); if(t.a<.5) discard;
	NORMAL=normalize((VIEW_MATRIX*vec4(cn,0.)).xyz); vec3 c=COLOR.rgb*mix(.80,1.12,smoothstep(.80,1.,t.r)); c=mix(c,c*vec3(1.55,1.35,.95),smoothstep(.52,.58,up+(t.r-.9)*.9)); ALBEDO=c;
}
void light(){ float d=dot(NORMAL,LIGHT); DIFFUSE_LIGHT+=LIGHT_COLOR/PI*(.15+.85*smoothstep(.05,.13,d))*mix(.45,1.,smoothstep(.35,.6,ATTENUATION)); }
