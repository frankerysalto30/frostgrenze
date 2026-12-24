shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D t_col : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cut=0.42;
uniform float sway=0.06;
uniform vec3 tint : source_color=vec3(1.0);
uniform float back=0.25;
global uniform float g_wind;
varying float v_ao;
void vertex(){
	vec3 o=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz; float t=TIME*(1.0+g_wind*1.6)+o.x*0.37+o.z*0.61;
	float k=COLOR.r*sway*(0.3+g_wind*2.2);
	vec3 off=vec3(sin(t*1.7+VERTEX.y*0.5)+g_wind*0.9,0.3*sin(t*2.9+VERTEX.x*2.0),cos(t*1.3+VERTEX.z*1.5))*k;
	VERTEX+=(inverse(MODEL_MATRIX)*vec4(off,0.0)).xyz; v_ao=COLOR.g;
}
void fragment(){
	vec4 c=texture(t_col,UV); float d=length(VERTEX);
	ALPHA=clamp((c.a-cut)/max(fwidth(c.a),0.0001)+0.5,0.0,1.0); ALPHA_SCISSOR_THRESHOLD=0.5;
	ALBEDO=c.rgb*tint*mix(0.35,1.0,v_ao); ROUGHNESS=0.95; BACKLIGHT=vec3(back)*c.rgb;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
