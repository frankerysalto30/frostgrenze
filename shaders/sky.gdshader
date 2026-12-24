shader_type sky;
uniform vec3 horizon : source_color=vec3(0.6,0.65,0.7);
uniform vec3 zenith : source_color=vec3(0.35,0.42,0.5);
uniform vec3 glow : source_color=vec3(0.9,0.7,0.5);
uniform float energy=1.0;
uniform float cover=0.6;
uniform float night=0.0;
uniform sampler2D t_noise : filter_linear_mipmap, repeat_enable;
void sky(){
	vec3 d=EYEDIR; float h=clamp(d.y,0.0,1.0);
	vec3 c=mix(horizon,zenith,pow(h,0.45));
	if(LIGHT0_ENABLED){ float s=max(dot(d,LIGHT0_DIRECTION),0.0); c+=glow*(pow(s,6.0)*0.25+pow(s,60.0)*0.35)*(1.0-cover*0.6);
		c+=glow*smoothstep(0.99975,0.99986,s)*7.0*(1.0-cover); }
	if(d.y>0.005){
		vec2 u=d.xz/(d.y+0.18)*0.16; float t=TIME*0.0012;
		float n=texture(t_noise,u+t).r*0.55+texture(t_noise,u*2.7-t*1.7).r*0.3+texture(t_noise,u*7.1+t*3.0).r*0.15;
		float k=smoothstep(0.75-cover*0.6,1.0-cover*0.35,n)*smoothstep(0.0,0.12,d.y);
		vec3 cl=mix(horizon*1.06,zenith*0.62,smoothstep(0.35,0.75,n)); c=mix(c,cl,k*0.85);
		if(night>0.0&&!AT_CUBEMAP_PASS){ vec3 g=floor(d*260.0); float s=fract(sin(dot(g,vec3(12.9898,78.233,37.719)))*43758.5453); c+=vec3(0.7,0.8,1.0)*step(0.9983,s)*night*(1.0-k)*fract(s*7919.0)*0.5/max(energy,0.02); }
	}
	COLOR=c*energy;
}
