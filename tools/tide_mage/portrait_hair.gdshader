shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;

// 每一束有自己的橫向位置與根到梢座標。明暗塊面和反光帶則由整顆頭統一控制。
uniform bool desert;
uniform bool braid;
varying vec3 local_p;

void vertex() {
	local_p = VERTEX;
}

float brush(float distance_to_stroke, float radius) {
	float aa = max(.008,.63*fwidth(distance_to_stroke));
	return 1.-smoothstep(radius-aa,radius+aa,abs(distance_to_stroke));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW)<0.) n = -n;
	NORMAL = n;
	float y = local_p.y;
	float u = UV.x;
	float t = UV.y;
	float angle = atan(local_p.x,local_p.z);
	float through = smoothstep(.02,.29,t)*(1.-smoothstep(.78,1.,t));
	float color_value = dot(COLOR.rgb,vec3(.32,.54,.14));
	float key = smoothstep(.06,.37,color_value);
	float flow = u+.058*sin(5.2*t+.9)+.021*cos(7.*t);
	float tip = smoothstep(.52,.99,t);
	// 帶有深色底層的整體髮色。髮冠壓暗，鬢髮漸亮。
	float cap = braid ? 1.-t : smoothstep(.27,.56,y);
	vec3 shade = desert ? vec3(.122,.079,.204) : vec3(.038,.04,.103);
	vec3 lit = desert ? vec3(.331,.270,.50) : vec3(.216,.221,.417);
	float value = clamp(.181+.742*key-.15*cap+.073*tip,0.,1.);
	if (!braid) {
		float fringe = smoothstep(.15,.26,local_p.z);
		if (desert) value = mix(value,.75+.15*key,.83*cap*fringe);
		else value = mix(value,.05+.21*key,cap*.64);
	}
	vec3 paint = mix(shade,lit,value)+.117*(COLOR.rgb-vec3(color_value));
	if (desert) paint -= vec3(.021,.017,.039);
	else paint += vec3(.012,.013,.019);
	// 分束線沿著實際髮流走。細束縮至一個像素時收掉次要筆觸。
	float crisp = 1.-smoothstep(.046,.22,fwidth(u));
	float groove = brush(flow+.68-.063*t,.044)*.77 + brush(flow-.823,.021)*.61;
	float gleam = brush(flow-.29+.062*t,.033)+.56*brush(flow+.383,.017);
	float ribbon = smoothstep(-.81,-.72,flow)*(1.-smoothstep(-.38,-.25,flow));
	paint *= 1.-(.42*groove+.15*ribbon)*through*crisp;
	paint += (desert ? vec3(.042,.027,.050) : vec3(.03,.047,.081))*gleam*crisp*through;
	// 略帶折角的高光跨過相鄰髮束。轉台轉動時它固定於髮流，沒有螢幕噪點。
	float crest = .314+.022*sin(3.*angle+.75)+.016*cos(7.*angle);
	float height = braid ? (.50-t)*.55 : y-crest;
	float stroke = height-.010*flow+.003*sin(flow*12.+2.*t);
	float islands = .5+.5*cos(9.*angle+.25*sin(flow*6.));
	float highlight = brush(stroke,.008+.009*islands)*smoothstep(.20,.77,islands);
	highlight *= .22+.65*smoothstep(-.71,-.05,u)*(1.-smoothstep(.52,.98,u));
	highlight += .38*brush(stroke-.019,.0036)*brush(u+.31,.17)*crisp;
	vec3 sheen = desert ? vec3(.20,.143,.235) : vec3(.127,.188,.287);
	paint += sheen*(.31*highlight+.069*brush(height,.034));
	if (desert && !braid) {
		// 額心瀏海的分線從頭帶下方向眉梢散開，大片亮面保留墨紫底色。
		float mask = smoothstep(.185,.245,local_p.z)*(1.-smoothstep(.124,.173,abs(local_p.x)));
		float s = local_p.x/(.175-.106*(y-.188));
		float arc = s+.072*sin(8.*y+3.*s);
		float taper = 1.-smoothstep(.235,.317,y);
		float part = brush(arc+.56,.016+.022*taper)+brush(arc-.595,.019+.016*taper);
		float split = brush(arc+.35,.006)+brush(arc-.402,.005);
		float stripe = brush(arc+.13,.18)+brush(arc-.75,.13);
		float bounce = brush(y-.269-.041*abs(s),.032);
		vec3 fringe = vec3(.268,.204,.412)+vec3(.039,.039,.069)*bounce;
		fringe += vec3(.022,.017,.031)*(stripe+.4*sin(20.*arc));
		fringe *= 1.-(.91*part+.62*split)*(1.-smoothstep(.229,.338,y));
		paint = mix(paint,fringe,.84*mask*(1.-smoothstep(.31,.344,y)));
	} else if (!desert) {
		// 耳側與斜瀏海的亮色沿著髮尖延伸。
		float tip_light = smoothstep(.138,.247,local_p.z)*(1.-smoothstep(.132,.271,y));
		paint += vec3(.039,.087,.191)*tip_light*(.45+.7*gleam*crisp);
	}
	// 後腦保留大塊亮面，避免冠部每束的亮暗切成小塊。
	if (!braid) {
		float crown = smoothstep(.38,.53,y);
		float plane = .58+.18*cos(3.*angle+.9)+.08*sin(18.*angle+6.*y);
		vec3 crown_color = mix(shade,lit,plane*(desert ? 1.12 : .29));
		paint = mix(paint,crown_color,crown*.57);
	}
	float facing = clamp(dot(n,VIEW),0.,1.);
	paint *= .78+.22*smoothstep(.035,.32,facing);
	vec3 dye = pow(max(paint,vec3(.001)),vec3(2.2));
	ALBEDO = dye*.37;
	EMISSION = dye*.57;
	ROUGHNESS = 1.;
}

void light() {
	float angle = dot(NORMAL,LIGHT);
	float edge = 1.-max(0.,dot(NORMAL,VIEW));
	float back = smoothstep(.61,.93,edge)*smoothstep(.12,.57,angle);
	vec3 energy = LIGHT_COLOR / PI * ATTENUATION;
	DIFFUSE_LIGHT += energy*mix(vec3(.24,.18,.43),vec3(.88,.85,.94),smoothstep(-.09,.125,angle));
	SPECULAR_LIGHT += energy*(desert ? vec3(.043,.025,.044) : vec3(.019,.034,.095))*back;
}
