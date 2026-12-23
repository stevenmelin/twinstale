shader_type spatial;
render_mode specular_disabled, depth_draw_never;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float stone = 0.0;
uniform float flash = 0.0;
void fragment(){ vec4 t=texture(tex,UV); ALBEDO=mix(mix(t.rgb,vec3(dot(t.rgb,vec3(.33))*.5+.08),stone),vec3(1.),flash); ALPHA=t.a; EMISSION=ALBEDO*.06*(1.-stone); }
void light(){ DIFFUSE_LIGHT+=LIGHT_COLOR/PI*mix(.6,1.,smoothstep(.0,.08,dot(NORMAL,LIGHT))*ATTENUATION); }
