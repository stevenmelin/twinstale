shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "res://shaders/pull.gdshaderinc"
uniform float pull = 0.0;
uniform float wobble = 0.0;
uniform float width = 0.012;
uniform float stone = 0.0;
void vertex(){
	float d=distance((MODEL_MATRIX*vec4(VERTEX,1.)).xyz,CAMERA_POSITION_WORLD);
	if(wobble>0.) VERTEX+=NORMAL*sin(VERTEX.y*5.+VERTEX.x*4.+TIME*4.)*wobble;
	if(pull>0.&&rift_pull.w>.001){ vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; VERTEX+=(suck(w)-w)*mat3(MODEL_MATRIX); }
	VERTEX+=NORMAL*width*clamp(d/7.,.55,3.2)*(1.-smoothstep(45.,70.,d));
}
void fragment(){ ALBEDO=mix(COLOR.rgb*.16+vec3(.012,.012,.035),vec3(.03),stone); }
