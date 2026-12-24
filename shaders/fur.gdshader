shader_type spatial;
render_mode diffuse_burley, cull_back;
// Fell in Schichten: jede Schicht liegt etwas weiter aussen und zeigt nur noch die laengeren Haare
uniform sampler2D t_noise : filter_linear_mipmap, repeat_enable;
uniform float layer=0.0;
uniform float len=0.026;
uniform vec3 back : source_color=vec3(0.20,0.21,0.23);
uniform vec3 belly : source_color=vec3(0.52,0.53,0.53);
uniform float lift=0.0; // so viel hoeher sitzt der Rumpf als beim Wolf
varying vec3 p; varying vec3 n0;
void vertex(){
	p=CUSTOM0.xyz; n0=CUSTOM1.xyz; float k=smoothstep(0.24,0.50,p.y-lift)*(1.0-smoothstep(0.66,0.76,-p.z)*0.9);
	VERTEX+=(NORMAL*0.9+vec3(0.0,-0.35,0.55)*layer)*len*layer*k;
}
float tri(vec3 q){ vec3 w=pow(abs(n0),vec3(4.0)); w/=w.x+w.y+w.z; return texture(t_noise,q.zy).r*w.x+texture(t_noise,q.xz).r*w.y+texture(t_noise,q.xy).r*w.z; }
void fragment(){
	float h=tri(p*vec3(26.0,26.0,7.0)); float a=tri(p*0.9+0.3); float strand=smoothstep(0.30,0.70,h);
	if(layer>0.01 && strand<layer*0.95) discard;
	float up=smoothstep(0.42,0.80,p.y-lift+n0.y*0.16+(a-0.5)*0.25); vec3 c=mix(belly,back,up); c=mix(c,back*0.55,smoothstep(0.82,0.95,-p.z)*step(p.y,0.90+lift)*0.8);
	c*=mix(0.45,1.15,layer)*mix(0.7,1.25,strand); float f=smoothstep(0.62,0.92,a*0.6+h*0.22+max(n0.y,0.0)*0.33); c=mix(c,vec3(0.62,0.69,0.76),f*0.6);
	ALBEDO=c; ROUGHNESS=0.95; SPECULAR=0.15;
}
