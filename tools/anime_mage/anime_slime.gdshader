shader_type spatial;
render_mode specular_disabled, shadows_disabled;
#include "res://tools/anime_mage/anime_light.gdshaderinc"
#include "res://tools/anime_mage/slime_jelly.gdshaderinc"
// 潮汐軟泥。和人物用同一套兩階明暗，另外畫出果凍的通透：背光側透出一彎亮光，身體裡有慢慢上浮的氣泡。
// 花紋和五官畫在變形前的位置，壓扁、彈起時會跟著身體走。
instance uniform vec4 mood : instance_index(2) = vec4(0.); // 閉眼、兇、驚訝、張口，各 0–1
instance uniform vec4 gaze : instance_index(3) = vec4(0.); // 視線 x、y，1 忍痛 2 暈眩 3 沒有五官，身體裡的時間
instance uniform vec4 coat : instance_index(4) = vec4(0.); // 裹泥、石化、結霜、受擊閃亮，各 0–1
uniform float lean = .72;

const vec3 FOAM = vec3(.560,.945,.905);
const vec3 SPRAY = vec3(.900,1.,.975); // 浪尖
const vec3 TOP = vec3(.290,.815,.860);
const vec3 LOW = vec3(.105,.615,.755);
const vec3 HEM = vec3(.095,.365,.575);
const vec3 INK = vec3(.090,.085,.225);
const vec2 EYE = vec2(.136,.292);  // 眼睛中心
const vec2 LID = vec2(.0445,.0720); // 半寬、半高

varying vec3 p;
varying float blur;
varying float jelly_body; // 只有果凍的部分會透光
varying float flat_paint; // 五官不受明暗影響
varying float tip;
varying float roomy; // 凹處小於 1
varying vec3 watcher;     // 鏡頭在身體座標裡的位置
varying vec3 rest_normal;

void vertex() {
	p = VERTEX;
	watcher = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	rest_normal = NORMAL;
	tip = COLOR.r;
	roomy = COLOR.g;
	wobble(VERTEX,NORMAL,COLOR.r);
}

float edge(float d, float w) {
	return smoothstep(-w,w,d);
}

float grain(vec3 c) {
	return fract(sin(dot(c,vec3(127.1,311.7,74.7)))*43758.5453);
}

// 線段的距離，畫眉線、閉眼和忍痛的 > <。
float stroke(vec2 q, vec2 a, vec2 b) {
	vec2 ab = b-a;
	return length(q-a-ab*clamp(dot(q-a,ab)/dot(ab,ab),0.,1.));
}

// 石化的裂紋：最近兩個格點的距離差，另外傳回這一塊石頭的深淺。立體格點，浪尖不會擠成一束。
vec2 crack(vec3 q) {
	vec3 c = floor(q);
	float near = 9., next = 9., shade = 0.;
	for (int i = 0; i<27; i++) {
		vec3 o = c+vec3(float(i%3),float(i/3%3),float(i/9))-1.;
		float seed = grain(o);
		float d = length(q-o-.15-.7*vec3(seed,grain(o+17.3),grain(o+41.9)));
		if (d<near) {
			next = near;
			near = d;
			shade = seed;
		} else {
			next = min(next,d);
		}
	}
	return vec2(next-near,shade);
}

void face(inout vec3 paint, inout float solid) {
	if (gaze.z>2.5 || p.z<.05 || p.y<.13 || p.y>.42) return;
	float right = step(0.,p.x); // 角色自己的左右不重要，兩眼對稱
	vec2 q = vec2(abs(p.x)-EYE.x,p.y-EYE.y);
	float px = fwidth(p.x)+fwidth(p.y);
	float w = max(px*.55,.0009);
	float hurt = gaze.z;
	float shut = clamp(mood.x,0.,1.);
	vec2 size = LID*vec2(1.+.10*mood.z,(1.+.16*mood.z));
	if (hurt>1.5) {
		// 暈眩：兩圈轉動的漩渦。
		vec2 e = q/(LID*vec2(1.10,.86));
		float r = length(e);
		float turn = fract(r*1.9-atan(e.y,e.x)/6.2831853+gaze.w*.8);
		float line = edge(.24-abs(turn-.5),.07)*(1.-edge((r-1.)*LID.x,w));
		paint = mix(paint,INK,line);
		solid = max(solid,line);
	} else if (hurt>.5) {
		// 忍痛：兩眼擠成 > <。
		float d = min(stroke(q,vec2(.030,.030),vec2(-.030,.0)),stroke(q,vec2(-.030,.0),vec2(.030,-.030)));
		float line = 1.-edge(d-.0095,w);
		paint = mix(paint,INK,line);
		solid = max(solid,line);
	} else if (shut>.92) {
		float bow = q.y+.030-.018*pow(q.x/.046,2.);
		float line = (1.-edge(abs(bow)-.0085,w))*(1.-edge(abs(q.x)-.045,w));
		paint = mix(paint,INK,line);
		solid = max(solid,line);
	} else {
		vec2 e = q/size;
		float oval = 1.-pow(pow(abs(e.x),2.3)+pow(abs(e.y),2.3),1./2.3);
		// 上眼瞼：眨眼時往下蓋，生氣時內側壓得更低。
		float roof = mix(1.02,-.80,shut)-mood.y*(.30-.62*e.x)*(1.-shut);
		float inside = edge(oval*size.x,w)*(1.-edge((e.y-roof)*size.y,w));
		// 上半深藍、下緣一彎亮青，和人物的虹膜同一種畫法。
		vec3 iris = mix(vec3(.110,.330,.640),INK,edge(e.y+.10+.30*e.x*e.x,.10));
		iris = mix(iris,vec3(.340,.800,.930),1.-edge(e.y+.50+.34*e.x*e.x,.06));
		vec2 g = vec2(p.x-(right*2.-1.)*EYE.x,q.y)/size-gaze.xy*.18;
		float glint = 1.-edge(length((g-vec2(-.26,.40))*vec2(1.,1.25))-.34,.08);
		glint = max(glint,1.-edge(length((g-vec2(.34,-.42))*vec2(1.,1.3))-.17,.08));
		iris = mix(iris,vec3(1.),glint);
		paint = mix(paint,iris,inside);
		solid = max(solid,inside);
		// 眼瞼的墨線只在壓低時加粗，平常維持乾淨的圓眼。
		float brow = max(mood.y,shut);
		float line = (1.-edge(abs(e.y-roof)*size.y-.0075,w))*edge((1.12-abs(e.x))*size.x,w)*step(.05,brow);
		paint = mix(paint,INK,line);
		solid = max(solid,line);
	}
	// 嘴：平常沒有，警覺時小小一圓，追人時抿成倒彎，出手時大張。
	vec2 m = vec2(p.x,p.y-.212);
	float open = mood.w;
	if (open>.05) {
		vec2 s = vec2(mix(.030,.074,open),mix(.018,.050,open));
		vec2 e = (m+vec2(0.,.010*open))/s;
		float jaw = 1.-length(vec2(e.x,e.y*(e.y>0. ? 1.9 : 1.)));
		float inside = edge(jaw*s.x,w);
		vec3 mouth = mix(vec3(.330,.090,.230),vec3(.900,.380,.470),1.-edge(length(vec2(e.x,(e.y+.95)*1.3))-.62,.05));
		// 上唇垂下兩顆小尖牙。
		float fang = (e.y+.16)*.40-abs(abs(e.x)-.50);
		mouth = mix(mouth,vec3(.97,.99,1.),edge(fang*s.x,w)*step(.5,open));
		paint = mix(paint,mouth,inside);
		float rim = 1.-edge(abs(jaw*s.x)-.0052,w);
		paint = mix(paint,INK,rim);
		solid = max(solid,max(inside,rim));
	} else {
		float curve = m.y-.010+6.5*m.x*m.x+.004;
		float line = (1.-edge(abs(curve)-.0058,w))*(1.-edge(abs(m.x)-.036,w))*step(.5,max(mood.y,hurt));
		paint = mix(paint,INK,line);
		solid = max(solid,line);
	}
}

void fragment() {
	vec3 n = normalize(NORMAL);
	blur = clamp(length(fwidth(n))*.60,.012,.09);
	float hem = p.y-hem_line(p);
	float cap = p.y-foam_line(p);
	float wh = max(fwidth(hem)*.7,.0006);
	float wc = max(fwidth(cap)*.7,.0006);
	float in_hem = 1.-edge(hem,wh);
	float in_foam = edge(cap,wc);
	jelly_body = (1.-in_hem)*(1.-in_foam);
	flat_paint = 0.;

	vec3 paint = mix(LOW,TOP,smoothstep(.12,.44,p.y));
	vec3 dark = paint*vec3(.36,.660,.830);
	// 浪沫在果凍上壓一道影子，看得出是蓋在上面。
	float under = edge(cap+.019,wc);
	paint = mix(paint,paint*vec3(.55,.80,.90),under);

	// 身體裡的氣泡。視線往內折一點，鏡頭轉動時會和表面錯開，看起來真的在裡面。
	vec3 ray = normalize(normalize(p-watcher)*.62-normalize(rest_normal)*.38);
	for (int i = 0; i<5; i++) {
		float s = float(i);
		float turn = s*2.4+.7;
		float rise = fract(gaze.w*(.045+.012*s)+s*.37);
		vec3 c = vec3(cos(turn)*.17,.10+.34*rise,sin(turn)*.17);
		c.x += .015*sin(gaze.w*1.7+s);
		float r = (.014+.006*mod(s,3.))*smoothstep(0.,.10,rise)*(1.-smoothstep(.86,1.,rise));
		float t = max(0.,dot(c-p,ray));
		float d = length(c-p-ray*t);
		float w = max(fwidth(d)*.7,.0006);
		float disc = 1.-edge(d-r,w);
		float ring = disc*edge(d-r*.70,w);
		paint = mix(paint,FOAM,.30*disc+.45*ring);
		dark = mix(dark,FOAM*vec3(.62,.80,.94),.25*disc+.40*ring);
	}

	float grazing = 1.-abs(dot(n,VIEW));
	// 邊緣一圈較亮的青色，像光從薄的地方透出來。
	float shell = edge(grazing-.66,.030);
	paint = mix(paint,vec3(.620,.955,.955),.42*shell);
	dark = mix(dark,vec3(.360,.800,.925),.55*shell);

	// 裙邊朝上的面亮一階，每個凸起各有一道短短的水光。
	float turn_nine = atan(p.x,p.z)*1.4323945; // 9/2π，一個凸起佔 1
	float lobe = floor(turn_nine+.5);
	float reach = length(p.xz);
	float long_dash = .012+.022*fract(lobe*.37+.2);
	vec2 dash = vec2((turn_nine-lobe)*.31+.012,reach-.4515-.0125*cos(turn_nine*6.2831853));
	float glide = 1.-edge(length(vec2(max(abs(dash.x)-long_dash,0.),dash.y))-.0052,max(fwidth(reach)*.8,.0008));
	glide *= step(.03,p.y);
	vec3 hem_paint = mix(HEM,vec3(.400,.800,.880),.80*glide);
	paint = mix(paint,hem_paint,in_hem);
	dark = mix(dark,mix(HEM*vec3(.55,.62,.76),vec3(.160,.450,.620),.6*glide),in_hem);
	// 裙邊上緣一道浪沫線。
	float lace = 1.-edge(abs(hem-.0035)-.0060,wh);
	paint = mix(paint,vec3(.600,.945,.930),lace);
	dark = mix(dark,vec3(.300,.690,.790),lace);
	vec3 froth = mix(FOAM,SPRAY,smoothstep(.10,.75,tip));
	// 浪花之間的凹處慢慢沉下去，正面才看得出三撮是立體的。
	froth = mix(froth*vec3(.480,.800,.860),froth,smoothstep(.45,1.,roomy));
	paint = mix(paint,froth,in_foam);
	dark = mix(dark,froth*vec3(.44,.73,.83),in_foam);

	// 高光：左上一塊斜長的亮斑，旁邊一小點。形狀俐落，不散開。
	vec2 h = n.xy-vec2(-.470,.440);
	h = mat2(vec2(.80,.60),vec2(-.60,.80))*h;
	float shine = 1.-length(h/vec2(.090,.215));
	vec2 dot_at = n.xy-vec2(-.640,.170);
	float drop_shine = 1.-length(dot_at/vec2(.055,.065));
	float gloss = max(edge(shine,max(fwidth(shine)*.8,.02)),edge(drop_shine,max(fwidth(drop_shine)*.8,.02)))*jelly_body*step(.165,p.y);

	face(paint,flat_paint);
	paint = mix(paint,vec3(.955,1.,1.),gloss*(1.-flat_paint)*.92);
	dark = mix(dark,vec3(.780,.950,.985),gloss*.85);

	// 裹泥：由頭頂往下淌。石化：整隻灰石加裂紋。結霜：蒙上一層淡藍白。
	float drip = .385-.075*abs(sin(atan(p.x,p.z)*3.5+.8))-.030*cos(atan(p.x,p.z)*2.+.4);
	float mud = edge(p.y-mix(.80,drip,smoothstep(0.,1.,coat.x)),max(fwidth(p.y),.0008))*step(.01,coat.x);
	vec3 clay = mix(vec3(.470,.330,.220),vec3(.620,.460,.320),gloss);
	clay *= 1.-.22*(1.-edge(p.y-drip-.016,max(fwidth(p.y),.0008))); // 滴痕下緣厚一點
	paint = mix(paint,clay,mud);
	dark = mix(dark,clay*vec3(.62,.54,.62),mud);
	jelly_body *= 1.-mud;
	float stone = 0.;
	vec3 rock = vec3(1.);
	if (coat.y>.01) {
		// 從腳底往上石化。
		stone = edge(coat.y*1.05-p.y/.80+.012*sin(atan(p.x,p.z)*9.),.006);
		vec2 slab = crack(p*7.2+3.7);
		rock = mix(vec3(.665,.650,.660),vec3(.585,.570,.595),step(.52,slab.y));
		rock = mix(vec3(.330,.310,.350),rock,edge(slab.x-.055,.018));
	}
	rock *= 1.-.42*flat_paint;
	paint = mix(paint,rock,stone);
	dark = mix(dark,rock*vec3(.66,.64,.76),stone);
	jelly_body *= 1.-stone;
	paint = mix(paint,vec3(.835,.945,1.),.52*coat.z);
	dark = mix(dark,vec3(.600,.760,.930),.52*coat.z);
	paint = mix(paint,vec3(1.),.72*coat.w);
	dark = mix(dark,vec3(.86,.97,1.),.72*coat.w);

	dark = mix(dark,paint*vec3(.90,.93,.98),flat_paint*(1.-stone));
	vec3 ratio;
	cel(paint,dark,ALBEDO,EMISSION,ratio);
	dusk = ratio;
	shelter = 0.;
	ROUGHNESS = 1.;
}

void light() {
	vec3 power = LIGHT_COLOR/PI*ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 key = key_light(LIGHT,VIEW,lean);
		float d = dot(NORMAL,key);
		float lit = edge(d-.10,blur);
		// 光穿過身體，從背光側的下緣透出一彎亮光。
		float through = edge(-.18-d,.05)*edge(d+.72,.10)*jelly_body*(1.-flat_paint);
		DIFFUSE_LIGHT += power*mix(dusk,vec3(1.),max(lit,.55*through));
		float rim = smoothstep(.64,.72,1.-abs(dot(NORMAL,VIEW)))*smoothstep(.10,.35,dot(NORMAL,LIGHT));
		DIFFUSE_LIGHT += power*rim*.36;
	} else {
		float lit = smoothstep(-.04,.10,dot(NORMAL,key_light(LIGHT,VIEW,.25)));
		DIFFUSE_LIGHT += min(power,vec3(1.6))*(.20+.50*lit);
	}
}
