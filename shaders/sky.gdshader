shader_type sky;
uniform vec3 horizon : source_color=vec3(0.6,0.65,0.7);
uniform vec3 zenith : source_color=vec3(0.35,0.42,0.5);
uniform vec3 glow : source_color=vec3(0.9,0.7,0.5);
uniform float energy=1.0;
uniform float cover=0.6;
uniform float night=0.0;
uniform float aurora=0.0;
uniform float halo=0.0;
uniform sampler2D t_noise : filter_linear_mipmap, repeat_enable;
void sky(){
	vec3 d=EYEDIR; float h=clamp(d.y,0.0,1.0);
	vec3 c=mix(horizon,zenith,pow(h,0.45));
	float s=LIGHT0_ENABLED?max(dot(d,LIGHT0_DIRECTION),0.0):0.0; float veil=1.0-cover*0.75; float shade=0.0;
	c+=glow*(pow(s,5.0)*0.16+pow(s,40.0)*0.30+pow(s,400.0)*0.9)*veil;
	if(d.y>0.005){
		vec2 u=d.xz/(d.y+0.18)*0.16; float t=TIME*0.0012;
		float n=texture(t_noise,u+t).r*0.55+texture(t_noise,u*2.7-t*1.7).r*0.3+texture(t_noise,u*7.1+t*3.0).r*0.15;
		float k=smoothstep(0.75-cover*0.6,1.0-cover*0.35,n)*smoothstep(0.0,0.12,d.y);
		// Wolken: zur Sonne hin duenner Rand hell, dicke Mitte dunkler
		float n2=texture(t_noise,u+t+LIGHT0_DIRECTION.xz*0.012).r*0.6+texture(t_noise,u*2.7-t*1.7+LIGHT0_DIRECTION.xz*0.02).r*0.4;
		vec3 cl=mix(horizon*1.12,mix(zenith,horizon,0.35)*0.78,smoothstep(0.35,0.75,n)); cl+=glow*(clamp((n-n2)*2.2,0.0,0.35)+pow(s,14.0)*0.35*(1.0-k*0.6))*veil;
		c=mix(c,cl,k*0.88); shade=k;
		if(night>0.0&&!AT_CUBEMAP_PASS){ vec3 g=floor(d*260.0); float st=fract(sin(dot(g,vec3(12.9898,78.233,37.719)))*43758.5453); c+=vec3(0.7,0.8,1.0)*step(0.9983,st)*night*(1.0-k)*fract(st*7919.0)*0.5/max(energy,0.02); }
	}
	// Sonne oder Mond
	c+=(night>0.5?vec3(0.55,0.62,0.75)*1.6:glow*22.0)*smoothstep(0.99972,0.99988,s)*(1.0-shade*0.93)*(1.0-smoothstep(0.7,1.0,cover));
	// Halo und Nebensonnen: Eisnebel an klaren, kalten Tagen, 22 Grad um die Sonne
	if(halo>0.001&&LIGHT0_ENABLED){
		float an=acos(clamp(dot(d,LIGHT0_DIRECTION),-1.0,1.0)); float x=(an-0.384)/0.020; float ring=x<0.0?exp(-x*x*3.0):exp(-x*0.55);
		float side=exp(-pow((d.y-LIGHT0_DIRECTION.y)/0.035,2.0)); vec3 tint=mix(vec3(1.25,0.72,0.45),vec3(0.85,0.95,1.1),smoothstep(-0.8,1.2,x));
		c+=glow*tint*halo*ring*(0.055+side*0.42)*(1.0-shade*0.8)*smoothstep(0.0,0.06,d.y);
	}
	// Nordlicht: senkrecht verschmierte Baender im Norden
	if(aurora>0.001&&d.y>0.02){
		vec2 a=vec2(atan(d.x,-d.z)*0.55,d.y); float w=texture(t_noise,vec2(a.x*0.35+TIME*0.0016,0.3)).r; float band=0.16+w*0.42;
		float ray=texture(t_noise,vec2(a.x*1.5+w*0.7,TIME*0.004)).r*0.6+texture(t_noise,vec2(a.x*4.0-TIME*0.003,0.7)).r*0.4; ray=smoothstep(0.18,0.85,ray);
		float up=a.y-band; float v=smoothstep(-0.035,0.0,up)*exp(-max(up,0.0)*(5.5-3.0*ray)); float w2=texture(t_noise,vec2(a.x*0.6-TIME*0.0021,0.85)).r; float up2=a.y-0.08-w2*0.3; v+=0.5*smoothstep(-0.03,0.0,up2)*exp(-max(up2,0.0)*9.0)*ray;
		vec3 ac=mix(vec3(0.10,0.85,0.42),vec3(0.35,0.22,0.75),smoothstep(0.02,0.42,up)); c+=ac*v*(0.25+ray)*aurora*0.60*(1.0-shade*0.8)*smoothstep(-0.55,0.25,-d.z);
	}
	COLOR=c*energy;
}
