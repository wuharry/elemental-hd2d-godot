shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;

varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec3 normal = normalize(NORMAL);
	if(dot(normal,VIEW)<0.) normal = -normal;
	NORMAL = normal;
	float a = atan(p.x,p.z);
	float u = UV.x;
	float t = UV.y;
	float value = smoothstep(.46,.972,dot(COLOR.rgb,vec3(.35,.52,.13)));
	float edge = smoothstep(.07,.46,abs(dot(normal,VIEW)));
	float root = smoothstep(.315,.43,p.y);
	float strand = smoothstep(.02,.24,t)*(1.-smoothstep(.80,.995,t));
	float flow = u+.075*sin(4.*t+1.);
	float aa = 1.-smoothstep(.085,.30,fwidth(flow));
	float comb = smoothstep(.32,.75,cos(flow*18.+.65))*strand*aa;
	float streak = .5+.5*sin(23.*a+1.8*cos(8.*a)+t*4.);
	// 帽簷下的高光偏冷。向耳側延伸時分成有長短差的亮面。
	float height = p.y-.278-.018*cos(5.*a)-.007*sin(3.*a)+.014*u+.003*cos(11.*u);
	float ribbon = (1.-smoothstep(.008,.027,abs(height)))*smoothstep(-.4,.84,cos(8.*a+.51*sin(6.*u)));
	float shine = (.39+.48*value+.094*comb*streak)*mix(.63,1.,edge);
	vec3 color = mix(vec3(.056,.039,.078),vec3(.229,.208,.276),shine);
	color *= (1.-.34*root)*(.954+.046*comb);
	color += vec3(.105,.11,.159)*ribbon*shine;
	color += vec3(.025,.022,.03)*streak*strand*aa*(1.-smoothstep(.01,.05,abs(flow-.44)));
	vec3 dye = pow(color,vec3(2.2));
	EMISSION = dye*.50;
	ALBEDO = dye*.45;
	ROUGHNESS = 1.;
}

void light() {
	vec3 light = ATTENUATION * LIGHT_COLOR / PI;
	float lit = smoothstep(-.12,.09,dot(NORMAL,LIGHT));
	DIFFUSE_LIGHT += light*mix(vec3(.23,.17,.31),vec3(.86,.82,.94),lit);
}
