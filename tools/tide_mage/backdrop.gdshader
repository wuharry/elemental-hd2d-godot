shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, fog_disabled;
uniform bool desert = true;
uniform vec2 framing = vec2(1.,1.);

void vertex() {
	POSITION = vec4(VERTEX.xy, .0001, 1.);
}

float seed(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx + 33.33);
	return fract((q.x + q.y)*q.z);
}

vec3 lanterns(vec2 p, float key) {
	vec2 cell = floor(p);
	float light = seed(cell+key);
	vec2 d = fract(p)-.5-.45*(vec2(seed(cell+3.),seed(cell+81.))-.5);
	float r = .025+.139*light*light;
	float halo = length(d)/r;
	float brightness = .28*exp(-halo*halo*.38)+.57*(1.-smoothstep(.66,1.21,halo));
	vec3 tint = mix(vec3(.55,.86,1.),vec3(1.,.64,.26),step(.38,seed(cell-83.)));
	vec2 edge = abs(fract(p)-.5);
	return tint*smoothstep(.46,.96,light)*brightness*(1.-smoothstep(.40,.5,max(edge.x,edge.y)));
}

void fragment() {
	vec2 p = vec2((UV.x-.5)*VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,.5-UV.y);
	float ground = framing.y/framing.x;
	float vignette = smoothstep(.17,1.08,length(p*vec2(1.4,1.)));
	vec3 rgb;
	if(desert) {
		// 遠層砂岩與斜切的日光。
		rgb = mix(vec3(.89,.683,.462),vec3(1.,.912,.69),smoothstep(-.42,.18,p.y+.39*p.x));
		float ledge = .06-.115*sin(p.x*4.1+.25)-.10*smoothstep(.27,.31,p.x);
		float cliff = -.07+.14*cos(p.x*4.-.26)-.18*smoothstep(.23,.27,-p.x);
		rgb = mix(rgb,vec3(.835,.584,.388),.34*smoothstep(cliff-.02,cliff+.035,p.y));
		rgb = mix(rgb,vec3(.758,.505,.361),.50*smoothstep(ledge-.035,ledge+.028,p.y));
		rgb += vec3(.131,.098,.042)*smoothstep(.19,.6,p.x-.58*p.y);
		rgb += .28*lanterns(p*8.,2.);
	} else {
		// 冷月、模糊燈火與水面色帶。
		rgb = mix(vec3(.073,.144,.306),vec3(.063,.597,.788),smoothstep(-.48,.08,p.y-.17*p.x));
		rgb += vec3(.056,.18,.193)*exp(-dot(p+vec2(.13,.026),p+vec2(.13,.026))*7.);
		float bank = smoothstep(-.12,.28,p.y+.08*sin(p.x*5.));
		rgb = mix(rgb,vec3(.102,.18,.308),bank);
		rgb += .69*lanterns(p*5.,45.)+.32*lanterns(p*11.,3.);
		rgb += .088*vec3(1.,.81,.6)*exp(-pow(abs(p.y-.34+.16*p.x)*14.,2.));
	}
	float floor_mask = smoothstep(ground-.116,ground-.02,p.y);
	rgb = mix(rgb,desert ? vec3(.932,.769,.60) : vec3(.299,.469,.623),.84*floor_mask);
	vec2 contact = vec2(p.x*framing.x,(p.y-ground)*framing.x);
	rgb *= 1.-.28*exp(-dot(contact*vec2(3.3,45.),contact*vec2(3.3,45.)));
	rgb *= 1.-.24*vignette;
	rgb += (seed(FRAGCOORD.xy)-.5)*.009;
	ALBEDO = pow(max(rgb,vec3(.001)),vec3(2.2));
}
