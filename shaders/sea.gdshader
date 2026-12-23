shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
varying vec3 wp;
float h(vec2 p){ p=fract(p*vec2(.1031,.1030)); p+=dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x); }
float n2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	float d=length(wp.xz-CAMERA_POSITION_WORLD.xz);
	vec2 p=wp.xz*.09;
	float a=n2(p+TIME*.05)-n2(p*1.7-TIME*.04+5.);
	float w=smoothstep(.030,.012,abs(a))*step(.45,n2(p*.35+3.));
	vec3 c=mix(vec3(.04,.36,.47),vec3(.06,.45,.54),step(.5,n2(p*.25+TIME*.02)));
	c=mix(c,vec3(.82,.95,.92),w*smoothstep(130.,30.,d));
	c=mix(c,vec3(.62,.82,.66),smoothstep(60.,380.,d));
	ALBEDO=c;
}
