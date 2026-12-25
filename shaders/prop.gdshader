shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Gescannte Gegenstaende (Poly Haven): eigene Texturen, im Freien Schnee auf der Oberseite
uniform sampler2D t_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float snow = 0.0;
varying vec3 v_wn; varying vec3 v_wp;
void vertex(){ v_wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; v_wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	vec3 c=texture(t_col,UV).rgb*tint; vec3 a=texture(t_arm,UV).rgb; float s=0.0;
	if(snow>0.0){
		float ns=texture(t_noise,v_wp.xz*0.23).r*0.5+texture(t_noise,v_wp.xz*1.7+v_wp.y).r*0.5;
		s=smoothstep(0.45,0.62,v_wn.y+(ns-0.5)*0.9-(1.0-snow)*0.6);
	}
	ALBEDO=mix(c,vec3(0.80,0.84,0.90),s); AO=mix(a.r,1.0,s); ROUGHNESS=mix(a.g,0.85,s); METALLIC=a.b*(1.0-s);
	NORMAL_MAP=texture(t_nrm,UV).xyz; NORMAL_MAP_DEPTH=1.0-s*0.8;
}
