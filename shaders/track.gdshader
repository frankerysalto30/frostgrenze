shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_burley, specular_disabled, shadows_disabled, cull_disabled;
// Fussabdruck: Vertiefung mit hellem Rand, Form und Normale werden berechnet
uniform float clock=0.0;
varying flat vec4 cd;
void vertex(){ cd=INSTANCE_CUSTOM; }
float sole(vec2 u,float side){
	u.x+=side*0.10*(u.y-0.1)*(u.y-0.1)*2.0; float fr=length((u-vec2(0.0,-0.36))/vec2(0.50,0.52)); float he=length((u-vec2(0.0,0.50))/vec2(0.38,0.34));
	float k=0.35; float h=clamp(0.5+0.5*(he-fr)/k,0.0,1.0); return mix(he,fr,h)-k*h*(1.0-h);
}
void fragment(){
	vec2 u=UV*2.0-1.0; u*=1.15; float s=sole(u,cd.y); float e=0.03;
	float hx=smoothstep(0.62,1.05,sole(u+vec2(e,0.0),cd.y))-smoothstep(0.62,1.05,sole(u-vec2(e,0.0),cd.y)); float hy=smoothstep(0.62,1.05,sole(u+vec2(0.0,e),cd.y))-smoothstep(0.62,1.05,sole(u-vec2(0.0,e),cd.y));
	float in_=1.0-smoothstep(0.70,1.0,s); float rim=smoothstep(0.80,1.0,s)*(1.0-smoothstep(1.0,1.22,s));
	float tread=in_*(0.5+0.5*sin(u.y*26.0)); float age=clamp((clock-cd.x)/420.0,0.0,1.0);
	ALBEDO=mix(vec3(0.86,0.90,0.95),vec3(0.42,0.49,0.60),in_*(0.85+0.15*tread)); ROUGHNESS=0.9;
	NORMAL=normalize(NORMAL-(TANGENT*hx+BINORMAL*hy*0.6)*2.2);
	ALPHA=clamp(in_*0.80+rim*0.35,0.0,1.0)*(1.0-smoothstep(0.55,1.0,age))*(1.0-smoothstep(40.0,68.0,-VERTEX.z));
}
