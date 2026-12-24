shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// COLOR.r = Weg/festgetretener Schnee, COLOR.g = Eis
uniform sampler2D t_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D s_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D r_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D r_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=NORMAL; }
float hsh(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void fragment(){
	float big=texture(t_noise,wp.xz*0.012).r, mid=texture(t_noise,wp.xz*0.09).r, fine=texture(t_noise,wp.xz*0.9).r;
	float slope=wn.y;
	float dist=length(CAMERA_POSITION_WORLD-wp);
	// Windrippel
	vec2 wd=normalize(vec2(0.9,0.45)); float ph=dot(wp.xz,wd)*3.2+mid*9.0;
	float rip=sin(ph)*0.5+0.5; float ripm=smoothstep(0.45,0.75,big)*(1.0-COLOR.r)*exp(-dist*0.03);
	vec3 sn=texture(s_nrm,wp.xz*0.22).xyz*2.0-1.0; vec3 sn2=texture(s_nrm,wp.xz*0.045).xyz*2.0-1.0;
	float far=smoothstep(60.0,260.0,dist);
	vec3 n=normalize(wn+vec3(sn.x,0.0,sn.y)*0.30+vec3(sn2.x,0.0,sn2.y)*0.5+vec3(wd.x,0.0,wd.y)*cos(ph)*0.10*ripm);
	vec3 c=mix(vec3(0.70,0.745,0.81),vec3(0.86,0.885,0.92),mid*0.6+fine*0.4);
	c*=0.93+0.07*rip*ripm;
	float r=0.82;
	// Weg
	float path=smoothstep(0.25,0.75,COLOR.r+(fine-0.5)*0.55); vec3 pc=mix(vec3(0.45,0.45,0.46),vec3(0.27,0.245,0.22),smoothstep(0.45,0.7,mid*0.5+fine*0.5));
	c=mix(c,pc,path*0.75); r=mix(r,0.7,path);
	// Fels an Steilhaengen (triplanar)
	// In der Ferne traegt grosses Rauschen die Kante, sonst sieht man die Kacheln
	float broad=texture(t_noise,wp.xz*0.004+wp.y*0.003).r; float rk=smoothstep(0.80,0.66,slope+(mix(mid,broad,far)-0.5)*mix(0.22,0.34,far)+(fine-0.5)*0.12*(1.0-far));
	if(rk>0.001){
		vec3 w=pow(abs(wn),vec3(4.0)); w/=w.x+w.y+w.z; vec3 q=wp*0.13;
		vec3 rc=texture(r_col,q.zy).rgb*w.x+texture(r_col,q.xz).rgb*w.y+texture(r_col,q.xy).rgb*w.z;
		if(far>0.0){ vec3 f=wp*0.021; vec3 rf=texture(r_col,f.zy).rgb*w.x+texture(r_col,f.xz).rgb*w.y+texture(r_col,f.xy).rgb*w.z; rc=mix(rc,rf*(0.75+0.5*broad),far*0.85); }
		vec3 a=texture(r_nrm,q.zy).xyz*2.0-1.0,b=texture(r_nrm,q.xz).xyz*2.0-1.0,d=texture(r_nrm,q.xy).xyz*2.0-1.0;
		vec3 rn=normalize(wn+vec3(0.0,a.y,a.x)*w.x+vec3(b.x,0.0,b.y)*w.y+vec3(d.x,d.y,0.0)*w.z); rn=normalize(mix(rn,wn,far*0.65));
		float ledge=smoothstep(0.62,0.85,rn.y+(fine-0.5)*0.4*(1.0-far*0.8)+far*(0.10+(broad-0.5)*0.5)); rc=vec3(dot(rc,vec3(0.33)))*0.4+rc*0.6;
		rc=mix(rc*0.9,c,ledge); c=mix(c,rc,rk); n=normalize(mix(n,rn,rk)); r=mix(r,0.9,rk);
	}
	// Eis
	float ice=smoothstep(0.45,0.6,COLOR.g+(mid-0.5)*0.35);
	if(ice>0.001){
		float cr=abs(texture(t_noise,wp.xz*0.055).r-0.5)*2.0; float cr2=abs(texture(t_noise,wp.xz*0.21+7.0).r-0.5)*2.0;
		float l=1.0-smoothstep(0.0,0.035,cr)*smoothstep(0.0,0.05,cr2);
		vec3 ic=mix(vec3(0.055,0.10,0.13),vec3(0.16,0.24,0.29),big); ic=mix(ic,vec3(0.55,0.63,0.68),l*0.55);
		float dust=smoothstep(0.50,0.68,mid*0.6+fine*0.4); ic=mix(ic,vec3(0.72,0.76,0.82),dust);
		c=mix(c,ic,ice); r=mix(r,mix(0.12,0.8,dust),ice); n=normalize(mix(n,wn,ice*0.9));
	}
	// Glitzern
	float sp=0.0;
	if(dist<16.0){ vec2 g=floor(wp.xz*170.0); float h=hsh(g); vec3 vd=normalize(CAMERA_POSITION_WORLD-wp); sp=step(0.9965,h)*pow(max(0.0,sin(h*900.0+dot(vd,vec3(31.0,17.0,23.0)))),12.0)*(1.0-dist/16.0)*(1.0-ice)*(1.0-rk)*(1.0-path); }
	ALBEDO=c; ROUGHNESS=mix(r,0.15,sp); SPECULAR=mix(0.35,0.5,ice); METALLIC=0.0; EMISSION=vec3(0.0); ALBEDO+=sp*0.5;
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
}
