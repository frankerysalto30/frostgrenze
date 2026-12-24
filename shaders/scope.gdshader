shader_type spatial;
render_mode unshaded;
// Oszilloskop: Zielkurve (gruen), eigene Kurve (bernstein). x: Wellen, y: Hoehe 1-5, z: Form (0 Sinus, 1 Rechteck, 2 Dreieck)
uniform vec3 goal=vec3(3.0,3.0,0.0);
uniform vec3 own=vec3(1.0,1.0,0.0);
uniform float power=0.0;
uniform float hit=0.0;
float wave(float p,float f){
	float s=sin(p*TAU);
	if(f<0.5) return s;
	if(f<1.5) return clamp(s*14.0,-1.0,1.0);
	return asin(s)*2.0/PI;
}
float line(vec2 q,vec3 k,float t){
	float e=0.004; float y=wave(q.x*k.x+t,k.z)*k.y*0.085; float y2=wave((q.x+e)*k.x+t,k.z)*k.y*0.085;
	float d=abs(q.y-y)/sqrt(1.0+pow((y2-y)/e,2.0)*0.35); return smoothstep(0.011,0.003,d)+0.35*smoothstep(0.05,0.0,d);
}
void fragment(){
	vec2 q=vec2(UV.x,0.5-UV.y); vec3 c=vec3(0.004,0.014,0.010);
	vec2 g=abs(fract(vec2(UV.x*8.0,q.y/0.085)+0.5)-0.5); c+=vec3(0.02,0.07,0.05)*(smoothstep(0.03,0.0,g.x)+smoothstep(0.04,0.0,g.y));
	c+=vec3(0.15,1.3,0.55)*line(q,goal,TIME*0.02); c+=mix(vec3(1.2,0.55,0.08),vec3(0.6,1.4,0.6),hit)*0.8*line(q,own,TIME*0.02);
	c*=0.93+0.07*sin(UV.y*420.0); ALBEDO=c*power+vec3(0.006,0.008,0.008);
}
