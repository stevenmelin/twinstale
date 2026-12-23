shader_type spatial;
render_mode specular_disabled;
// Two-tone light with soft rim. Vertex colour = paint colour; vertex alpha < 0.5 = glowing.
uniform float stone : hint_range(0,1) = 0.0;
uniform float flash : hint_range(0,1) = 0.0;
uniform float paint : hint_range(0,1) = 0.0;
uniform float rim : hint_range(0,1) = 0.35;
varying vec3 wp;
varying vec3 wn;
float h(vec2 p){ p=fract(p*vec2(.1031,.1030)); p+=dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x); }
float n2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; wn=normalize(MODEL_NORMAL_MATRIX*NORMAL); }
void fragment(){
	vec3 c=COLOR.rgb;
	if(paint>0.){
		vec3 a=abs(wn);
		vec2 q=a.y>.6?wp.xz:(a.x>a.z?wp.zy*vec2(1.,.55):wp.xy*vec2(1.,.55));
		float n=n2(q*.42)*.65+n2(q*1.5+7.)*.35;
		c*=mix(1.,.86,smoothstep(.50,.54,n)*paint);
		c*=mix(1.,1.13,smoothstep(.37,.33,n)*paint);
	}
	float g=dot(c,vec3(.3,.55,.15));
	c=mix(c,vec3(g*.55+.24)*vec3(.95,1.,1.02),stone);
	c=mix(c,vec3(1.),flash);
	ALBEDO=c;
	float f=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	EMISSION=c*smoothstep(.66,.74,f)*rim*(1.-paint)*.55+c*flash;
	if(COLOR.a<.5) EMISSION+=c*1.3*(1.-stone);
}
void light(){
	float d=dot(NORMAL,LIGHT);
	float l=smoothstep(.02,.09,d)*smoothstep(.35,.6,ATTENUATION);
	DIFFUSE_LIGHT+=LIGHT_COLOR/PI*(l+.10*smoothstep(.6,.66,d)*l);
}
