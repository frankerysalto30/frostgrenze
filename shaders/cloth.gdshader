shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 tint : source_color=vec3(0.1);
uniform float rough=0.95;
uniform float frost=0.0;
uniform float torn=0.0;
uniform float weave=1.0;
uniform sampler2D t_noise : filter_linear_mipmap, repeat_enable;
varying vec3 p; varying vec3 n0;
void vertex(){ p=VERTEX; n0=NORMAL; }
float tri(vec3 q,vec3 w){ return texture(t_noise,q.zy).r*w.x+texture(t_noise,q.xz).r*w.y+texture(t_noise,q.xy).r*w.z; }
void fragment(){
	vec3 w=pow(abs(n0),vec3(4.0)); w/=w.x+w.y+w.z;
	float big=tri(p*1.1,w), mid=tri(p*4.0,w), fold=tri(vec3(p.x*1.6,p.y*5.5,p.z*1.6),w);
	if(torn>0.0&&mid*0.5+big*0.5<torn*(0.62+0.5*smoothstep(1.3,0.5,p.y)*0.9)) discard;
	float th=sin(p.y*1500.0)*0.5+0.5; float d=length(VERTEX); th=mix(th,0.5,smoothstep(0.4,1.6,d));
	float near=smoothstep(0.35,1.2,length(VERTEX)); vec3 c=tint*mix(1.0,mix(0.78,1.2,mid),0.35+0.65*near)*mix(0.88,1.1,th*weave); c*=mix(1.0,1.9,near);
	float f=smoothstep(0.45,1.25,mid*0.35+big*0.4+max(n0.y,0.0)*0.35+fold*0.12)*step(0.001,frost)*min(0.25+frost,1.0);
	ALBEDO=mix(c,vec3(0.62,0.68,0.75),f*0.55); ROUGHNESS=mix(rough,0.75,f); SPECULAR=0.25; RIM=0.15; RIM_TINT=0.6;
	float bk=mix(0.4,1.0,near); float bx=dFdx((fold*0.035+mid*0.006)*bk), by=dFdy((fold*0.035+mid*0.006)*bk); vec3 dpx=dFdx(VERTEX), dpy=dFdy(VERTEX); vec3 N=normalize(NORMAL); vec3 r1=cross(dpy,N), r2=cross(N,dpx); float det=dot(dpx,r1);
	NORMAL=normalize(abs(det)*N-sign(det)*(bx*r1+by*r2)); 
}
