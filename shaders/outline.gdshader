shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float width = 0.012;
uniform float stone = 0.0;
void vertex(){
	float d=distance((MODEL_MATRIX*vec4(VERTEX,1.)).xyz,CAMERA_POSITION_WORLD);
	VERTEX+=NORMAL*width*clamp(d/7.,.55,3.2)*(1.-smoothstep(45.,70.,d));
}
void fragment(){ ALBEDO=mix(COLOR.rgb*.16+vec3(.012,.012,.035),vec3(.03),stone); }
