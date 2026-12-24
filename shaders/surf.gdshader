shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Triplanares PBR-Material mit Schnee auf nach oben zeigenden Flaechen
uniform sampler2D t_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_rgh : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float saturation = 1.0;
uniform float scale = 0.5;
uniform float metallic = 0.0;
uniform float rough_add = 0.0;
uniform float normal_strength = 1.0;
uniform float snow = 0.0;
uniform float spec=0.5;
uniform bool local_space = false;
uniform bool swap_xy = false;
varying vec3 v_p; varying vec3 v_n; varying vec3 v_wn; varying vec3 v_wp;
void vertex(){
	v_wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; v_wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz);
	v_p=local_space?VERTEX:v_wp; v_n=local_space?NORMAL:v_wn;
}
vec2 sw(vec2 u){ return swap_xy?u.yx:u; }
void fragment(){
	vec3 w=pow(abs(v_n),vec3(6.0)); w/=w.x+w.y+w.z;
	vec3 p=v_p*scale; vec2 ux=sw(p.zy), uy=sw(p.xz), uz=sw(p.xy);
	vec3 c=texture(t_col,ux).rgb*w.x+texture(t_col,uy).rgb*w.y+texture(t_col,uz).rgb*w.z;
	float r=texture(t_rgh,ux).r*w.x+texture(t_rgh,uy).r*w.y+texture(t_rgh,uz).r*w.z;
	vec3 n1=texture(t_nrm,ux).xyz*2.0-1.0, n2=texture(t_nrm,uy).xyz*2.0-1.0, n3=texture(t_nrm,uz).xyz*2.0-1.0;
	if(swap_xy){ n1.xy=n1.yx; n2.xy=n2.yx; n3.xy=n3.yx; }
	vec3 d=vec3(0.0,n1.y,n1.x)*w.x+vec3(n2.x,0.0,n2.y)*w.y+vec3(n3.x,n3.y,0.0)*w.z;
	vec3 nn=normalize(v_n+d*normal_strength);
	c=mix(vec3(dot(c,vec3(0.3,0.6,0.1))),c,saturation)*tint;
	float dirt=texture(t_noise,v_wp.xz*0.07+v_wp.y*0.05).r; c*=mix(0.65,1.1,dirt);
	float met=metallic; r=clamp(r+rough_add,0.05,1.0);
	if(snow>0.0){
		float ns=texture(t_noise,v_wp.xz*0.23).r*0.6+texture(t_noise,v_wp.xz*1.3).r*0.4;
		vec3 wn=local_space?normalize((MODEL_MATRIX*vec4(nn,0.0)).xyz):nn;
		float s=smoothstep(0.42,0.62,v_wn.y*0.75+wn.y*0.25+(ns-0.5)*0.75-(1.0-snow)*0.6);
		c=mix(c,vec3(0.80,0.84,0.90),s); r=mix(r,0.85,s); met=mix(met,0.0,s); nn=normalize(mix(nn,v_n,s*0.8));
	}
	ALBEDO=c; ROUGHNESS=r; METALLIC=met; SPECULAR=spec;
	vec3 on=local_space?(MODEL_NORMAL_MATRIX*nn):nn;
	NORMAL=normalize((VIEW_MATRIX*vec4(on,0.0)).xyz);
}
