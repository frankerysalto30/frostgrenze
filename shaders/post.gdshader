shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D t_frost : filter_linear, repeat_enable;
uniform float frost=0.0;
uniform float hurt=0.0;
uniform float grey=0.0;
void fragment(){
	vec2 uv=SCREEN_UV; vec2 q=uv-0.5; float r=length(q*vec2(1.0,0.85));
	float f=texture(t_frost,uv*vec2(2.2,1.25)).r;
	float edge=smoothstep(0.78-frost*0.50,1.02-frost*0.30,r+f*0.34*step(0.001,frost))*smoothstep(0.0,0.08,frost);
	vec2 o=(vec2(f,texture(t_frost,uv*1.7+0.3).r)-0.5)*0.035*edge;
	vec3 c=texture(screen,uv+o).rgb;
	float g=dot(c,vec3(0.3,0.59,0.11)); c=mix(vec3(g),c,0.84-grey*0.7);
	c*=mix(1.0,0.62,smoothstep(0.35,0.80,r));
	c=mix(c,vec3(0.74,0.82,0.90)*(0.35+0.65*f)*(0.25+g),edge*0.8);
	c=mix(c,vec3(0.32,0.02,0.01),hurt*smoothstep(0.15,0.75,r)*0.8);
	float n=fract(sin(dot(FRAGCOORD.xy+fract(TIME)*61.0,vec2(12.9898,78.233)))*43758.5453); c+=(n-0.5)*0.022;
	COLOR=vec4(c,1.0);
}
