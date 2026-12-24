shader_type canvas_item;
// Wanderkarte: Relief, Hoehenlinien, Wald, Wege und Eis aus den Gelaendedaten
uniform sampler2D t_h : filter_linear, repeat_disable;
uniform sampler2D t_c : filter_linear, repeat_disable;
uniform sampler2D t_tree : filter_linear, repeat_disable;
uniform sampler2D t_noise : filter_linear_mipmap, repeat_enable;
uniform float crop=0.86;
float hh(vec2 u){ return texture(t_h,u).r; }
void fragment(){
	vec2 u=(UV-0.5)*crop+0.5; vec2 e=vec2(1.2/257.0,0.0); float h=(hh(u)*2.0+hh(u+e)+hh(u-e)+hh(u+e.yx)+hh(u-e.yx))/6.0;
	vec2 g=vec2(hh(u+e)-hh(u-e),hh(u+e.yx)-hh(u-e.yx))/4.8;
	float li=dot(normalize(vec3(-g.x,1.0,-g.y)),normalize(vec3(-0.6,0.9,-0.6)));
	float n=texture(t_noise,UV*1.3).r; vec3 c=vec3(0.79,0.75,0.65)*(0.93+0.14*n);
	c*=mix(0.62,1.10,smoothstep(0.35,1.0,li)); c=mix(c,vec3(0.90,0.89,0.86),smoothstep(22.0,50.0,h)*0.7);
	float tr=texture(t_tree,u).r; c=mix(c,vec3(0.42,0.50,0.40)*(0.75+0.4*li),clamp(tr*1.5,0.0,1.0)*0.62);
	vec3 col=texture(t_c,u).rgb; c=mix(c,vec3(0.52,0.63,0.68)*(0.94+0.1*n),smoothstep(0.35,0.55,col.g));
	float f5=h/4.0; float w=fwidth(f5); float l=1.0-smoothstep(0.0,1.4,abs(fract(f5-0.5)-0.5)/max(w,1e-4)); float f25=h/20.0; float w2=fwidth(f25); float l2=1.0-smoothstep(0.0,1.8,abs(fract(f25-0.5)-0.5)/max(w2,1e-4));
	float land=1.0-smoothstep(0.2,0.5,col.g); c=mix(c,vec3(0.45,0.31,0.20),max(l*0.30,l2*0.55)*land*(1.0-smoothstep(0.5,1.0,w)));
	float p=smoothstep(0.28,0.5,col.r); c=mix(c,vec3(0.30,0.20,0.13),p*0.75);
	// Blattrand und Knicke
	vec2 b=min(UV,1.0-UV); c*=0.72+0.28*smoothstep(0.0,0.05,min(b.x,b.y)+(n-0.5)*0.03); vec2 k=abs(fract(UV*vec2(4.0,3.0)+0.5)-0.5)*vec2(0.25,0.333); c*=0.94+0.06*smoothstep(0.0,0.004,min(k.x,k.y));
	COLOR=vec4(c,1.0);
}
