shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;
varying vec3 dir;
float h(vec2 p){ p=fract(p*vec2(.1031,.1030)); p+=dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x); }
float n2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ dir=VERTEX; }
void fragment(){
	vec3 d=normalize(dir); float y=d.y;
	vec3 c=mix(vec3(.80,.90,.80),vec3(.27,.66,.80),smoothstep(-.02,.22,y));
	c=mix(c,vec3(.07,.32,.62),smoothstep(.15,.85,y));
	float an=atan(d.x,d.z)*6.;
	// stacked, rounded cloud banks
	for(int i=0;i<3;i++){
		float k=float(i);
		float x=an*(1.+k*.35)+k*9.+TIME*.01*(3.-k);
		float t=.20-.062*k;
		float b=t*smoothstep(.36,.75,n2(vec2(x*.55,k*3.)))+.055*abs(sin(x*2.1+k))*n2(vec2(x*.9,4.))+.02*abs(sin(x*5.3+1.));
		float m=smoothstep(b,b-.006,y)*step(.02,b);
		vec3 cc=mix(vec3(.62,.82,.86),vec3(1.,.985,.92),smoothstep(b-.075,b-.066,y));
		c=mix(c,mix(cc,vec3(.80,.90,.84),smoothstep(.05,-.01,y)*.9),m);
	}
	vec3 sd=normalize(vec3(.55,.62,.35)); float s=dot(d,sd);
	c=mix(c,vec3(1.,.97,.80),smoothstep(.9965,.9970,s)); c+=vec3(.16,.13,.05)*smoothstep(.90,1.,s);
	ALBEDO=pow(c,vec3(1.9));
}
