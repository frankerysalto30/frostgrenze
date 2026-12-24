shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D t_col : source_color, filter_linear_mipmap;
uniform sampler2D t_nrm : hint_normal, filter_linear_mipmap;
uniform sampler2D t_noise : filter_linear_mipmap, repeat_enable;
varying vec3 p; varying vec3 n0;
void vertex(){ p=VERTEX; n0=NORMAL; }
void fragment(){
	vec3 w=pow(abs(n0),vec3(4.0)); w/=w.x+w.y+w.z; vec3 q=p*2.2;
	float a=texture(t_noise,q.zy).r*w.x+texture(t_noise,q.xz).r*w.y+texture(t_noise,q.xy).r*w.z; q=p*9.0;
	float b=texture(t_noise,q.zy).r*w.x+texture(t_noise,q.xz).r*w.y+texture(t_noise,q.xy).r*w.z;
	vec3 c=texture(t_col,UV).rgb; float g=dot(c,vec3(0.33)); c=mix(vec3(g),c,0.18)*vec3(0.36,0.43,0.48);
	c=mix(c,vec3(0.055,0.035,0.05),smoothstep(0.55,0.72,a)*0.75); float vein=1.0-smoothstep(0.0,0.045,abs(b-0.5)); c=mix(c,vec3(0.05,0.07,0.12),vein*0.5);
	float f=smoothstep(0.60,0.80,b*0.6+a*0.25+max(n0.y,0.0)*0.28); ALBEDO=mix(c,vec3(0.60,0.68,0.76),f*0.85); ROUGHNESS=mix(0.42,0.7,f); SPECULAR=0.6; NORMAL_MAP=texture(t_nrm,UV).xyz; NORMAL_MAP_DEPTH=1.3;
}
