shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "res://tools/anime_mage/anime_light.gdshaderinc"
#include "res://tools/anime_mage/anime_eye.gdshaderinc"
// 動漫臉。五官以平塗色塊畫在臉面上，睫毛是另外突出的網格 (COLOR.r 為 1)。臉面的 COLOR.g 標出下顎底面。
// 顏色全部是畫面上的 sRGB 值，不加 source_color。

uniform vec3 skin = vec3(.990,.910,.873);
uniform vec3 skin_dusk = vec3(.930,.765,.745);
uniform vec3 blush = vec3(.985,.700,.680);
uniform vec3 line_ink = vec3(.620,.300,.310);
uniform vec3 lash_ink = vec3(.125,.060,.115);
uniform vec3 lash_tip = vec3(.380,.150,.215);
uniform vec3 brow_ink = vec3(.250,.185,.300);
uniform vec3 iris_dark = vec3(.230,.018,.075);
uniform vec3 iris_mid = vec3(.720,.070,.150);
uniform vec3 iris_glow = vec3(1.,.430,.320);
uniform float stretch = 1.; // 五官的縱向比例，anime_face.gd 的 STRETCH
uniform float mouth_y = .083;
uniform float release = 0.;
uniform vec4 lip_shape = vec4(15.8,0.,0.,0.); // 半寬、嘴角抬起、左右差、圓唇
uniform vec2 glance = vec2(0.);
uniform float near_focus = 0.;
uniform sampler2D bangs_map : filter_linear, repeat_disable, hint_default_black;
uniform vec4 fringe_motion = vec4(0.);
const float ORIGIN = .028; // 縱向縮放的起點
const vec4 BANGS_AREA = vec4(-.18,.02,.36,.32); // 左下角與寬高，anime_hair.gd 用同一個範圍

varying vec3 p; // 換回設計高度，五官的數值都以它為準
varying vec2 front_view; // 實際高度，用來對齊瀏海的落影
varying vec3 axis_x;
varying vec3 axis_y;
varying vec3 axis_z;
varying float eyeball;
varying float underside;
varying float far;

void vertex() {
	// 離遠時睫毛加粗、虹膜加深，縮小後眼神仍然清楚。
	far = smoothstep(2.5,11.,-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).z);
	if (COLOR.r>.5) {
		// UV.x 是在眼瞼上的位置，UV.y 是離眼線的高度。閉眼時整排跟著下移並往下翻。
		float x = clamp(UV.x,-1.,1.);
		VERTEX.y += stretch*((lids(x).x-upper_open(x))*eye_region.w+UV.y*(1.1*far*(1.-blink)-1.55*blink*(1.-joy)));
		VERTEX.z -= .002*blink;
	}
	front_view = VERTEX.xy;
	p = vec3(VERTEX.x,ORIGIN+(VERTEX.y-ORIGIN)/stretch,VERTEX.z);
	underside = COLOR.r>.5 ? 0. : COLOR.g;
	axis_x = normalize(MODELVIEW_MATRIX[0].xyz);
	axis_y = normalize(MODELVIEW_MATRIX[1].xyz);
	axis_z = normalize(MODELVIEW_MATRIX[2].xyz);
}

float cover(float d) {
	float w = max(.00005,fwidth(d)*.65);
	return 1.-smoothstep(-w,w,d);
}

float blob(vec2 q, vec2 c, vec2 r) {
	vec2 v = (q-c)/r;
	return exp(-dot(v,v));
}

float oval(vec2 q, vec2 c, vec2 r) {
	return cover((length((q-c)/r)-1.)*min(r.x,r.y));
}

// 兩端收尖的弧線。bend 為中段往上拱的量，沿線的粗細由 grow 決定重心。
float brush(vec2 q, vec2 a, vec2 b, float bend, float size, float grow) {
	vec2 d = b-a;
	float t = clamp(dot(q-a,d)/dot(d,d),0.,1.);
	vec2 n = normalize(vec2(-d.y,d.x));
	if (n.y<0.) n = -n;
	vec2 c = a+d*t+n*bend*4.*t*(1.-t);
	float taper = pow(max(0.,sin(PI*pow(t,grow))),.72);
	return cover(length(q-c)-size*taper)*step(.004,t)*step(t,.996);
}

void layer(inout vec3 bright, inout vec3 dark, vec3 lit, vec3 shade, float a) {
	bright = mix(bright,lit,a);
	dark = mix(dark,shade,a);
}

// 眼球先畫眼白，再疊虹膜、瞳孔、上瞼落影和反光。side 只用來讓兩眼的反光落在同一側。
void paint_eye(vec2 q, float side, vec2 aim, inout vec3 bright, inout vec3 dark, inout float ball) {
	vec2 e = (q-eye_region.xy)/eye_region.zw;
	float x = clamp(e.x,-1.,1.);
	vec2 lid = lids(x);
	vec2 step_lid = (lids(min(1.,x+.03))-lids(max(-1.,x-.03)))/(min(1.,x+.03)-max(-1.,x-.03));
	vec2 lean = inversesqrt(1.+pow(step_lid*eye_region.w/eye_region.z,vec2(2.)));
	float above = (e.y-lid.x)*eye_region.w*lean.x;
	float below = (lid.y-e.y)*eye_region.w*lean.y;
	float beyond = (abs(e.x)-1.)*eye_region.z;
	float open = cover(max(max(above,below),beyond))*(1.-smoothstep(.86,.98,blink));

	// 眼尾和上眼皮帶一點暖色，雙眼皮只留一筆。
	float lid_tint = blob(e,vec2(.62,.70),vec2(.95,.75))*(1.-open);
	layer(bright,dark,mix(skin,blush,.62),mix(skin_dusk,blush*.86,.50),.42*lid_tint);
	float crease_y = mix(upper_open(x),lid.x,.55)+.50-.12*x;
	float crease = cover(abs(e.y-crease_y)*eye_region.w-.00095*smoothstep(-.72,-.10,e.x)*(1.-smoothstep(.72,1.06,e.x)));
	crease *= step(-.72,e.x)*step(e.x,1.06)*(1.-.75*blink);
	layer(bright,dark,mix(skin,line_ink,.58),mix(skin_dusk,line_ink,.55),crease);

	// 眼白與上瞼落影。
	float drop = lid.x-e.y;
	float cast = 1.-smoothstep(.32,.38,drop+.05*x);
	vec3 white = mix(vec3(.985,.972,.980),vec3(.775,.725,.835),cast);
	white = mix(white,vec3(.95,.80,.80),.5*blob(e,vec2(-1.,INNER),vec2(.20,.30)));
	vec2 center = vec2(-.040+aim.x*side,.035+aim.y);
	vec2 v = (e-center)/vec2(.645,.965);
	float r = length(v);
	float iris = cover((r-1.)*eye_region.z*.645);
	vec3 tone = mix(iris_glow,iris_mid,smoothstep(-.92,-.18,v.y));
	tone = mix(tone,iris_dark,smoothstep(-.02,.86,v.y));
	// 虹膜紋理只留很淡的放射線，遠看仍是乾淨的漸層。
	float ray = .5+.5*sin(atan(v.x,v.y)*23.);
	tone += (iris_glow-iris_mid)*.15*ray*smoothstep(.40,.62,r)*(1.-smoothstep(.74,.92,r))*smoothstep(.35,-.5,v.y);
	tone = mix(tone,iris_dark*.80,smoothstep(.80,.93,r));
	float crescent = smoothstep(.50,.56,r)*(1.-smoothstep(.78,.84,r))*smoothstep(-.18,-.48,v.y);
	tone = mix(tone,mix(iris_glow,vec3(1.,.93,.86),.45),.62*crescent);
	float pupil = cover((length((v-vec2(0.,.05))/vec2(.29,.37))-1.)*eye_region.z*.17);
	tone = mix(tone,iris_dark*.44,.94*pupil);
	tone = mix(tone,tone*vec3(.50,.42,.56),cast);
	vec2 g = vec2(v.x*side,v.y);
	tone = mix(tone,vec3(1.),oval(g,vec2(-.32,.36),vec2(.235,.200)));
	tone = mix(tone,mix(iris_glow,vec3(1.),.72),oval(g,vec2(.34,-.47),vec2(.105,.085)));
	tone = mix(tone,tone*tone*1.1,.45*far);
	vec3 eye_color = mix(white,tone,iris);
	layer(bright,dark,eye_color,eye_color*mix(vec3(.90,.84,.93),vec3(.93,.90,.95),iris),open);
	ball = open;

	// 上眼線墊在睫毛網格下面，下眼線由中段往眼尾加深，帶兩根短睫毛。
	float rim = cover(abs(above-.0008)-.0019*smoothstep(-1.,-.55,e.x))*step(abs(e.x),1.);
	layer(bright,dark,lash_ink,lash_ink,rim);
	float lower_size = .0013*smoothstep(-.50,.62,e.x);
	float lower = cover(abs(below-.0005)-lower_size)*step(-.55,e.x)*step(e.x,1.);
	layer(bright,dark,mix(line_ink,lash_ink,.60),lash_ink,.90*lower*(1.-.6*blink));
	for (int i=0; i<2; i++) {
		float root = .50+.27*float(i);
		vec2 a = vec2(root,lids(root).y-.02);
		float tick = brush(e*vec2(eye_region.z/eye_region.w,1.),a*vec2(eye_region.z/eye_region.w,1.),
				(a+vec2(.10+.03*float(i),-.20))*vec2(eye_region.z/eye_region.w,1.),.015,.030,.55);
		layer(bright,dark,mix(line_ink,lash_ink,.55),lash_ink,.85*tick*(1.-blink));
	}
}

void paint_mouth(vec2 q, float side, inout vec3 bright, inout vec3 dark) {
	float unit = .00100;
	float half_width = mix(lip_shape.x*.00118,.0092,lip_shape.w);
	float lift = (lip_shape.y+lip_shape.z*side)*unit*(1.-.6*release)+.0011;
	float t = q.x/half_width;
	float line = mouth_y+lift*t*t-.0007*(1.-t*t);
	// 下唇只留一小片柔和的影子，不畫出整圈嘴唇。
	float under = blob(q,vec2(0.,mouth_y-.0098-.010*release),vec2(.0105,.0030));
	layer(bright,dark,mix(skin,blush,.70),mix(skin_dusk,blush*.80,.55),.60*under);
	if (release>.01) {
		float top = line+.0012*release;
		float depth = (.0150*release)*pow(max(0.,1.-t*t),.62);
		float inside = cover(max(max(q.y-top,(top-depth)-q.y),(abs(t)-1.)*half_width));
		float down = clamp((top-q.y)/max(.0001,.0150*release),0.,1.);
		vec3 cave = mix(vec3(.560,.175,.205),vec3(.430,.105,.150),down);
		cave = mix(cave,vec3(.905,.450,.450),oval(q,vec2(0.,top-.0148*release),vec2(half_width*.62,.0060*release+.0004)));
		cave = mix(cave,vec3(.985,.955,.945),cover(max(top-.0030*release-q.y,(abs(t)-.72)*half_width))*step(.25,release));
		layer(bright,dark,cave,cave*vec3(.88,.80,.84),inside);
		float edge = cover(abs(max(q.y-top,(top-depth)-q.y))-.0006)*step(abs(t),1.);
		layer(bright,dark,line_ink,line_ink*.86,edge);
	}
	// 中段最細、兩端略深的一條線，嘴角各收一點。
	float weight = .00082+.00045*smoothstep(.45,.95,abs(t));
	float seam = cover(max(abs(q.y-line)-weight,(abs(t)-1.)*half_width));
	layer(bright,dark,mix(line_ink,vec3(.70,.26,.29),.45),line_ink*.88,seam*(1.-.5*release));
}

void paint_face(inout vec3 bright, inout vec3 dark, inout float ball) {
	vec2 q = vec2(abs(p.x),p.y);
	float side = p.x<0. ? -1. : 1.;
	float front = smoothstep(.02,.07,p.z);
	bright = skin;
	dark = skin_dusk;
	if (front<=0.) return;
	// 腮紅放在眼睛外下方，微笑時加深。
	float cheek = blob(q,vec2(.101,.139),vec2(.036,.017));
	layer(bright,dark,mix(skin,blush,.80),mix(skin_dusk,blush*.90,.60),(.34+.30*response.x)*cheek*front);

	// 鼻子只留鼻底一小筆和鼻尖一點亮。
	float nose = brush(p.xy,vec2(-.0052,.1090),vec2(.0062,.1092),-.0012,.0011,1.);
	layer(bright,dark,mix(skin,line_ink,.50),mix(skin_dusk,line_ink,.50),nose*front);
	layer(bright,dark,vec3(1.,.985,.965),mix(skin_dusk,vec3(1.),.35),.85*oval(p.xy,vec2(.0018,.1235),vec2(.0022,.0030))*front);

	// 眉毛前粗後細。專注時眉頭壓低，feeling.x 讓兩側眉梢錯開。
	float raise = .30*feeling.y*.034+.0040*response.x;
	vec2 head = vec2(.0385,.2480-.0090*focus+raise);
	vec2 tail = vec2(.1255,.2535+.0035*focus+raise+.0050*feeling.x*side);
	float brow = brush(q,head,tail,.0100,.0029,.55);
	layer(bright,dark,brow_ink,brow_ink*.92,.92*brow*front);

	vec2 aim = glance*vec2(1.,1.)+vec2(-.05*near_focus*side,0.);
	if (q.x<.150 && q.y>.135 && q.y<.258) paint_eye(q,side,aim,bright,dark,ball);
	if (q.x<.040 && q.y>.045 && q.y<.105) paint_mouth(vec2(p.x,p.y),side,bright,dark);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW)<0.) n = -n;
	NORMAL = n;
	float ball = 0.;
	float covered = 0.;
	vec3 bright;
	vec3 dark;
	vec3 ratio;
	if (COLOR.r>.5) {
		bright = mix(lash_ink,lash_tip,COLOR.g);
		dark = bright;
	} else {
		paint_face(bright,dark,ball);
		// 瀏海和鬢髮在臉上的落影，邊緣俐落，順著髮束的形狀往下錯開。
		vec2 at = (front_view+vec2(-.0050,.0165)+vec2(-fringe_motion.y,fringe_motion.z)*.8-BANGS_AREA.xy)/BANGS_AREA.zw;
		float hair = texture(bangs_map,vec2(at.x,1.-at.y)).r*smoothstep(.03,.08,p.z);
		covered = smoothstep(.44,.56,hair)*(1.-.55*ball);
	}
	cel(bright,dark,ALBEDO,EMISSION,ratio);
	dusk = ratio;
	shelter = covered;
	eyeball = ball;
	ROUGHNESS = 1.;
}

// 以光繞到側後方的角度決定每一點何時進暗面。分界是乾淨的弧線，不受鼻唇起伏干擾。
float face_lit(vec3 sun, vec3 eye) {
	vec2 flat_sun = sun.xz/max(.05,length(sun.xz));
	vec2 h = flat_sun+.80*eye.xz/max(.05,length(eye.xz));
	float turn = atan(abs(h.x),h.y)/PI;
	float side = h.x<0. ? -1. : 1.;
	float around = atan(p.x*side,p.z+.055);
	float t = .63+.30*around;
	float y = (p.y-.150)/.14;
	t -= .045*y*y;
	// 背光側鼻翼旁先暗下來一小塊，眼下留一片三角形的亮面，尖端朝嘴角。
	float away = -p.x*side;
	vec2 c = vec2(away-.030,p.y-.166);
	float patch = min(min(c.x,-c.y),(.052-c.x)*.60+(c.y+.034)*.80);
	t += .10*smoothstep(-.004,.012,patch);
	float wing = clamp(1.-(p.y-.106)/.024,0.,1.)*step(.106,p.y);
	t -= .17*step(.0,away)*(1.-smoothstep(.0105*wing,.0105*wing+.002,away))*step(.01,wing);
	return smoothstep(-.010,.010,t-turn);
}

void light() {
	vec3 power = LIGHT_COLOR/PI*ATTENUATION;
	vec3 sun = vec3(dot(axis_x,LIGHT),dot(axis_y,LIGHT),dot(axis_z,LIGHT));
	vec3 eye = vec3(dot(axis_x,VIEW),dot(axis_y,VIEW),dot(axis_z,VIEW));
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = face_lit(sun,eye)*(1.-shelter);
		lit = mix(lit,max(lit,.55),eyeball);
		// 下顎底面固定在暗面，邊緣沿著下顎骨，正面看不到。
		lit *= 1.-smoothstep(.35,.65,underside);
		DIFFUSE_LIGHT += power*mix(dusk,vec3(1.),lit);
		float rim = smoothstep(.62,.70,1.-abs(dot(NORMAL,VIEW)))*smoothstep(.10,.35,dot(NORMAL,LIGHT));
		DIFFUSE_LIGHT += power*rim*.22*(1.-eyeball);
	} else {
		float lit = smoothstep(-.05,.12,dot(NORMAL,key_light(LIGHT,VIEW,.25)));
		DIFFUSE_LIGHT += min(power,vec3(1.6))*(.25+.45*lit);
	}
}
