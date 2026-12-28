shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "res://tools/tide_mage/wizard_mouth.gdshaderinc"
// person 管膚色、虹膜、眉眼和表情。face_shape 只控制臉型對應的陰影與透視。
uniform int person = 0;
uniform int face_shape = 0;
uniform float mouth_z = 0.;
uniform vec4 eye_region = vec4(.0865,.210,.045,.036);
uniform vec2 iris_radius = vec2(.61,.71);
uniform int cut = 2;
uniform float blink = 0.;
uniform float focus = 0.;
uniform int expression = 0;
uniform int hair_tone = 0;
uniform bool forest_wizard = false;
uniform sampler2D fringe_map : filter_linear, repeat_disable;
uniform vec4 fringe_motion = vec4(0.);
// x 為嘴角與下瞼的提起量，y 為兩側表情的差。
uniform vec2 response = vec2(0.);
// x 是左右眉梢的偏移方向，y 是兩眼共同的上瞼高度變化。
uniform vec2 feeling = vec2(0.);
uniform vec2 glance = vec2(0.);
uniform float near_focus = 0.;
varying vec3 p;
varying vec3 sculpt;
varying vec3 right_axis;
varying vec3 up_axis;
varying vec3 fore_axis;
varying float head_view_x;
varying float eye_span;
// 由眼瞼曲線算出凹處、朝光面與眼球弧度，交給每一盞燈照明。
varying vec4 orbital_relief;
varying float fringe_depth;

void vertex() {
	if (forest_wizard) part_lips(VERTEX);
	p = VERTEX;
	sculpt = NORMAL;
	right_axis = normalize(MODELVIEW_MATRIX[0].xyz);
	up_axis = normalize(MODELVIEW_MATRIX[1].xyz);
	fore_axis = normalize(MODELVIEW_MATRIX[2].xyz);
	// 以頭部中心算一次朝向。左右眼共用同一個角度，斜視時虹膜不會逐像素扭曲。
	vec3 center = (MODELVIEW_MATRIX * vec4(0.,.21,.008,1.)).xyz;
	vec4 clip = PROJECTION_MATRIX * vec4(center,1.);
	eye_span = abs(PROJECTION_MATRIX[1][1] * length(MODELVIEW_MATRIX[1].xyz) * eye_region.w / max(.01,clip.w));
	head_view_x = PROJECTION_MATRIX[3][3] == 0. ? dot(right_axis,normalize(-center)) : right_axis.z;
}

float cover(float distance_to_edge) {
	float w = max(.00006,fwidth(distance_to_edge)*.62);
	return 1.-smoothstep(-w,w,distance_to_edge);
}
float ellipse(vec2 q, vec2 c, vec2 r){
	return cover(length((q-c)/r)-1.);
}
float stroke(vec2 q, vec2 a, vec2 b, float w1, float w2) {
	vec2 segment = b-a;
	float u = clamp(dot(q-a,segment)/dot(segment,segment),0.,1.);
	return cover(length(q-a-segment*u)-mix(w1,w2,u));
}
// 二次 Bezier 漸變筆刷（14 段高密採樣），讓睫毛、飛翼、雙眼皮、眉毛與唇線呈平滑手繪曲線。
float bezier_stroke(vec2 pos, vec2 A, vec2 B, vec2 C, float w0, float w1) {
	float best_d = 1e6;
	float best_t = 0.;
	vec2 prev = A;
	for (int i = 1; i <= 14; i++) {
		float t = float(i) / 14.;
		float mt = 1. - t;
		vec2 curr = mt*mt*A + 2.*mt*t*B + t*t*C;
		vec2 seg = curr - prev;
		float u = clamp(dot(pos - prev, seg) / max(dot(seg, seg), 1e-8), 0., 1.);
		float d = length(pos - (prev + seg * u));
		if (d < best_d) {
			best_d = d;
			best_t = (float(i - 1) + u) / 14.;
		}
		prev = curr;
	}
	return cover(best_d - mix(w0, w1, best_t));
}
float diamond(vec2 q, vec2 c, vec2 r) {
	vec2 d = abs((q-c)/r);
	return cover(d.x+d.y-1.);
}
float gaussian(vec2 q){
	return exp(-dot(q,q));
}

// 虹膜上緣藏在上瞼下，酒紅透光面與小片琥珀色反光分開。
// 兩眼的窗光同向，焦點、反射和眼瞼各自運動。
vec3 ruby_iris(vec2 uv, float side, float view_x) {
	vec2 v = vec2(uv.x*side,uv.y);
	float r = length(v);
	vec3 ink = vec3(.113,.055,.139);
	vec3 wine = vec3(.456,.115,.234);
	float bend = v.y-.24*v.x*v.x;
	vec3 c = mix(vec3(.752,.247,.315),wine,smoothstep(-.67,-.42,bend));
	c = mix(c,vec3(.217,.088,.205),smoothstep(-.13,.12,bend));
	// 虹膜下緣用不連續的石榴紅切面，讓上瞼的投影和深色瞳孔連成一塊。
	float pool = smoothstep(.46,.63,-v.y+.15*v.x)*smoothstep(.34,.57,r);
	float facets = diamond(v,vec2(.35,-.61),vec2(.36,.29))
		+.62*diamond(v,vec2(-.36,-.65),vec2(.23,.21));
	c = mix(c,vec3(.987,.505,.434),pool*.28+.45*facets);
	c = mix(c,ink,smoothstep(.81,.964,r));
	float aperture = 1.+.052*response.x-.12*focus-.085*near_focus;
	float pupil = length((v-vec2(.0,.036))/(vec2(.275,.364)*aperture));
	c = mix(c,vec3(.868,.409,.383),.30*cover(abs(pupil-1.12)-.091)*smoothstep(.07,.38,-v.y));
	c = mix(c,ink*.78,cover(pupil-1.));
	vec2 reflection = v-vec2(.26*view_x-.53*glance.x,-.36*glance.y);
	float cloud = gaussian((reflection-vec2(-.34,.18))/vec2(.62,.207));
	c += vec3(.09,.087,.151)*cloud;
	float window = ellipse(reflection,vec2(-.416,.044),vec2(.109,.083));
	float fleck = diamond(v,vec2(.51,-.385),vec2(.067,.091));
	return mix(c,vec3(1.,.983,.944),max(window,.73*fleck));
}

// 眼頭和眼尾共用閉眼位置。上瞼主導開合，視線略微牽動上瞼，瞳孔保持原形。
vec3 wizard_eye(vec3 skin, vec2 q, float side, float intent, float view_x, float small, out vec4 relief) {
	float x = q.x;
	float u = clamp(x,-1.,1.);
	float arc = max(.0001,1.-u*u);
	float open = 1.-blink;
	float lift = .74*feeling.y+(.023*feeling.x+.012*response.y)*side+.37*glance.y;
	// 眼頭與眼尾共用基線。專注時讓上瞼內側下壓，眼角仍然等高。
	float happy = smoothstep(.55,.98,response.x);
	float seam = mix(-.074-.359*arc,-.309+.226*arc,happy);
	float height = .422-.128*intent+lift-.041*response.x+.12*small;
	// 上瞼在虹膜上方近乎水平，兩端才向眼角收束。外側墨線稍厚，落筆點略低。
	float lid_arc = sqrt(arc*(1.+.70*u*u));
	float top = (height+(.061*intent-.057)*u)*lid_arc;
	float low = -(.578-.069*intent-.184*response.x-.19*glance.y)*pow(arc,.91);
	float y = q.y-mix(seam,-.046,open);
	float fold = y-top*open;
	float base = y-low*open;
	vec3 warm = vec3(.769,.393,.407);
	vec3 ink = vec3(.117,.065,.132);
	// 眉骨下方的凹面連到鼻根。眼皮摺線、睫毛的落影都跟隨眨眼。
	float edge = 1.-smoothstep(1.04,1.46,abs(x));
	float hollow = gaussian(vec2((x+.32)/.95,(q.y-.68+.15*intent)/.350))*edge*(1.-.32*blink);
	float inner = gaussian(vec2((x+1.046-.24*y)/.28,(y-.318)/.556))*edge*(1.-.26*blink);
	float outer_corner = gaussian(vec2((x-.926)/.276,(y-.038)/.237));
	float arc_width = 1.-smoothstep(.54,1.,abs(x));
	float crease_y = fold-(.293-.032*u-.098*u*u)*mix(1.22,1.,open);
	float fold_shade = gaussian(vec2((x+.214)/.901,(crease_y-.034)/.129))*arc_width;
	float lid = gaussian(vec2((x+.065)/.594,(crease_y+.084)/.067))*arc_width*open;
	lid += .35*blink*gaussian(vec2(x/.697,(y-.31)/.19))*arc_width;
	float lower_rim = gaussian(vec2((x-.015)/.652,(base+.069)/.065))*arc_width*open;
	float aperture = cover(max(abs(x)-1.,max(fold,-base)))*(1.-smoothstep(.79,.95,blink));
	float ridge = gaussian(vec2((x+.245)/.844,(q.y-1.109+.19*intent)/.201))*edge;
	relief = vec4(hollow+.74*inner, ridge+.96*lid+.74*lower_rim, x*side*aperture, y*aperture);
	vec3 color = mix(skin,vec3(.753,.505,.484),.169*hollow+.194*inner+.215*outer_corner*open);
	color = mix(color,vec3(.641,.396,.425),.197*fold_shade*open);
	color = mix(color,vec3(1.,.953,.862),.674*lid+.539*ridge);
	// 下眼瞼只在靠近外眼角處投下短影，眼下中央保留乾淨的大色面。
	float lower = gaussian(vec2((x-.522)/.426,(base+.157)/.108))*arc_width;
	color = mix(color,warm,.255*lower*open);
	color = mix(color,vec3(1.,.958,.875),.67*lower_rim);
	float away = smoothstep(.18,.70,-view_x*side);
	float toward = smoothstep(.20,.88,view_x*side);
	// 斜看時共用視線，避免近眼和遠眼的虹膜都往鼻根靠。
	float convergence = smoothstep(.20,.71,abs(view_x))*(1.-smoothstep(.76,.96,abs(view_x)));
	vec2 g = vec2(x+.154*toward-.062*away-glance.x*side,q.y-glance.y);
	g.x += convergence*(.067*away-.078*toward)+.046*near_focus;
	// 眼球轉成側面時，虹膜比眼白更快縮窄，眼尾和上瞼保持連續。
	float turn = smoothstep(.72,.996,view_x*side);
	// 正側面仍保留角膜前緣，避免瞳仁被鼻側眼瞼完全遮住。
	float edge_on = smoothstep(.90,.999,view_x*side);
	g.x += .013*turn-(face_shape==3 ? .135 : .243)*edge_on;
	g /= iris_radius+vec2(.016*away-.047*toward-.045*turn+.038*edge_on,-.010*turn);
	// 上瞼的投影在眼白兩端較深。眼尾背光，內眼角帶一點暖色。
	float shadow = smoothstep(-.26,-.184,fold-.041*u*u)*smoothstep(-.98,-.60,x);
	vec3 white = mix(vec3(.993,.976,.963),vec3(.679,.622,.750),.69*shadow);
	white = mix(white,warm,.38*smoothstep(.66,1.,abs(x)));
	vec3 ball = mix(white,ruby_iris(g,side,view_x),cover(length(g)-1.));
	ball *= mix(vec3(1.),vec3(.758,.694,.807),smoothstep(-.21,-.08,fold)*smoothstep(-1.,-.66,x));
	color = mix(color,ball,aperture);
	float crease = cover(abs(crease_y)-.019)*smoothstep(-.94,-.52,x)*(1.-smoothstep(.17,.75,x));
	color = mix(color,vec3(.524,.239,.279),.34*crease*open);
	// 單筆睫尾接在上瞼外側，閉眼時跟著瞼線收平。
	float width = (.042+.11*smoothstep(-1.,-.40,x)+.034*smoothstep(.13,.72,x))*mix(.62,1.,open)+.14*small;
	float upper = cover(max(abs(x)-1.,abs(fold-width*.278)-width*.603))*(1.-smoothstep(.91,1.,x));
	vec2 lash = vec2(x,y);
	float outer = height*open;
	float wing = bezier_stroke(lash,vec2(.74,.758*outer),vec2(.95,.46*outer),vec2(1.122,.29*outer),.088*mix(.42,1.,open),.001);
	float lashes = max(upper,wing);
	lashes = max(lashes,.69*stroke(lash,vec2(-.997,.0),vec2(-.951,.104*outer),.002,.019)*open);
	ink = mix(ink,vec3(.38,.182,.287),.64*gaussian(vec2((x+.13)/.55,(fold-.081)/.035)));
	color = mix(color,mix(ink,warm*.46,.51*smoothstep(.77,1.19,x)),lashes);
	float bottom = cover(abs(base+.014)-(.011+.012*smoothstep(.20,.79,x)));
	float accents = smoothstep(.06,.73,x)*(1.-smoothstep(.87,1.,x));
	color = mix(color,warm*.51,bottom*.88*accents*open);
	float fine = stroke(vec2(x,base),vec2(.725,.0),vec2(.847,-.126),.021,.001);
	color = mix(color,ink,.64*fine*open);
	// 內眼角留一小筆暖色，淚線的亮點略偏外側。
	float corner = gaussian(vec2((x+.932)/.086,(y+.014)/.052));
	color = mix(color,vec3(.761,.398,.390),corner*.56*open);
	float tear = gaussian(vec2((x-.21)/.31,(base+.05)/.026));
	color = mix(color,vec3(1.,.925,.848),.62*tear*open);
	// 俯視時單眼只佔兩三個像素。合併細高光，保留深紅瞳仁與開合的上瞼。
	vec2 dot_pos = vec2(g.x*.88,(y-.035*open)/.73);
	float pupil = cover(length(dot_pos)-1.)*open;
	vec3 iris_tone = mix(vec3(.355,.072,.155),ink,smoothstep(-.54,.11,y));
	return mix(color,iris_tone,small*pupil*.90);
}

// 上眼瞼的投影穿過虹膜；下緣保留一圈折射色，瞳孔與高光分開畫。
vec3 iris(vec2 uv, float side) {
	bool amber = person==1 && side>0.;
	vec3 top = vec3(.068,.079,.215);
	vec3 mid = vec3(.075,.422,.693);
	vec3 base = vec3(.33,.932,.963);
	if(person==1) {
		top = amber ? vec3(.24,.094,.081) : vec3(.098,.073,.226);
		mid = amber ? vec3(.672,.43,.159) : vec3(.227,.290,.566);
		base = amber ? vec3(.917,.741,.441) : vec3(.504,.799,1.);
	} else if(person==2) {
		top = vec3(.035,.081,.202);
		mid = vec3(.04,.408,.419);
		base = vec3(.131,.935,.686);
	}
	if(person==0 && hair_tone==3) {
		top = vec3(.139,.031,.082);
		mid = vec3(.475,.075,.161);
		base = vec3(.852,.264,.247);
	}
	float r = length(uv);
	float a = atan(uv.y,uv.x);
	vec3 glass = mix(base,mid,smoothstep(-.71,.015,uv.y));
	glass = mix(glass,top,smoothstep(-.01,.41,uv.y-.13*uv.x*uv.x));
	float rays = sin(16.*a+.9)*cos(9.*a)+.37*sin(27.*a-2.*r);
	float band = smoothstep(.33,.61,r)*(1.-smoothstep(.70,.89,r));
	glass += base*band*(.056+.14*rays)*(1.-smoothstep(-.16,.40,uv.y));
	float edge = smoothstep(.79,.985,r);
	glass = mix(glass,top,edge*.95);
	// 瞳孔上緣融入睫毛的陰影，底邊留細小反光。
	vec2 pup = uv-vec2(0.,.047);
	float pr = length(pup/vec2(.225,.34));
	if(person==1) {
		pr = abs(pup.x)/.224 + abs(pup.y)/.432;
	} else if(person==2) {
		pr = length(pup/vec2(.182,.297));
	}
	vec3 reflected = mix(base,vec3(1.),.43);
	glass = mix(glass,reflected,.63*cover(abs(pr-1.18)-.102)*(1.-smoothstep(-.26,.08,uv.y)));
	glass = mix(glass,top*.66,cover(pr-1.));
	if(person==1) {
		glass = mix(glass,mid*.58,cover(pr-.706));
		glass = mix(glass,reflected,.78*cover(abs(pr-.907)-.081)*smoothstep(.0,.30,-pup.y));
	}
	float crescent = ellipse(uv,vec2(.006,-.455),vec2(.553,.236))*(1.-ellipse(uv,vec2(.012,-.278),vec2(.497,.242)));
	glass = mix(glass,reflected,.66*crescent);
	// 讓下虹膜留一條亮邊，眼睛微瞇時仍能讀出顏色。
	glass = mix(glass,base,.36*band*smoothstep(.015,.36,-uv.y));
	float facet = diamond(uv,vec2(-.23,-.427),vec2(.097,.074)) + diamond(uv,vec2(.38,-.485),vec2(.082,.049));
	glass = mix(glass,vec3(1.,.938,.787),.89*facet);
	if(person==2) {
		float flower = ellipse(uv,vec2(0.,-.405),vec2(.192,.196));
		flower = max(flower,ellipse(vec2(abs(uv.x),uv.y),vec2(.25,-.54),vec2(.203,.171)));
		glass = mix(glass,vec3(.495,.99,.824),flower*.84);
	}
	vec2 v = vec2(uv.x*side,uv.y);
	float broad = gaussian((v-vec2(-.436,.172))/vec2(.32,.24));
	glass += vec3(.113,.105,.139)*broad;
	float shine = ellipse(v,vec2(-.439,.204),vec2(.132,.152));
	shine += ellipse(v,vec2(-.657,.027),vec2(.052,.047))*.89;
	shine += diamond(v,vec2(.43,-.357),vec2(.063,.079))*.91;
	shine += ellipse(v,vec2(.51,-.231),vec2(.034,.041))*.79;
	return mix(glass,vec3(1.03,1.04,1.),min(shine,1.));
}


// q 從內眼角 (-1) 指向外眼角 (+1)。眼線、摺線、睫毛共用眼瞼曲線。
vec3 eye(vec3 skin, vec2 q, float side, float intent, float joy) {
	float close = max(joy,blink);
	float open = (1.-close)*(1.-.18*intent);
	float x = q.x;
	float u = clamp(x,-1.,1.);
	float arc = max(.0001,1.-u*u);
	float slope = (person==0 ? .064 : (person==1 ? .106 : .266))+.086*intent;
	float closed = (-.081-.132*arc)*blink*(1.-joy)+(.044+.27*arc)*joy;
	// 內眼角的切線較平，虹膜外側才到最高點，眼尾向上收筆。
	float y = q.y-slope*x-closed;
	float top = (person==0 ? .638 : .606)*(.985+.148*u)*pow(arc,person==0 ? .544 : .658)*open;
	float low = -(person==0 ? .481 : (person==1 ? .47 : .515))*(1.-.067*u)*pow(arc,.56)*open;
	if (person==1) top -= .035*arc*open;
	float fold = y-top;
	float corner = smoothstep(.32,1.,x);
	float warmth = gaussian(vec2((x-.38)/1.04,(y-.50)/.36));
	vec3 warm = person==1 ? vec3(.58,.277,.184) : vec3(.795,.387,.411);
	vec3 ink = person==2 ? vec3(.121,.051,.125) : vec3(.134,.057,.081);
	vec3 color = mix(skin,warm,.24*warmth*open);
	float rose = gaussian(vec2((x-.94)/.236,(y-.04)/.22));
	color = mix(color,warm,.46*rose*open);
	float aperture = cover(max(abs(x)-1.,max(fold,low-y)));
	vec2 g = vec2((x+.023-glance.x*side)/(person==2 ? .56 : .565),(q.y-.046-glance.y)/.786);
	vec3 white = mix(vec3(.998,.988,.977),vec3(.788,.753,.857),smoothstep(-.32,-.132,fold));
	white = mix(white,warm,.22*smoothstep(.66,1.,abs(x)));
	vec3 ball = mix(white,iris(g,side),cover(length(g)-1.));
	ball *= mix(vec3(1.),vec3(.70,.645,.801),smoothstep(-.233,-.114,fold));
	color = mix(color,ball,aperture*(1.-smoothstep(.78,.96,close)));
	// 眼摺與主線間留一筆淺色的上眼瞼。
	float crease = cover(abs(fold-.334+.116*u*u)-.015)*smoothstep(-.83,-.37,x)*(1.-smoothstep(.52,.85,x));
	color = mix(color,warm*.80,.75*crease*open);
	color = mix(color,vec3(1.,.848,.755),.32*gaussian(vec2((x+.18)/.61,(fold-.221)/.048))*open);
	// 筆壓從眼頭到外側逐漸加厚，末端提筆。眨眼時整束睫毛跟著上瞼。
	float t = smoothstep(-1.038,-.14,x);
	float width = (.018+(person==0 ? .157 : .193)*t+.112*corner)*mix(1.,.50,close);
	float upper = cover(max(abs(x)-1.,abs(fold-width*.29)-width*.66));
	vec2 lash_uv = vec2(x,y);
	float wing = bezier_stroke(lash_uv,vec2(.57,.563*open),vec2(.947,.356*open),vec2(1.26,.443*open),.112,.002);
	float tail = bezier_stroke(lash_uv,vec2(.82,.347*open),vec2(1.047,.405*open),vec2(1.083,.681*open),.057,.002);
	float flick = bezier_stroke(lash_uv,vec2(.934,.191*open),vec2(1.079,.13*open),vec2(1.188,.227*open),.060,.002);
	float root = cover(max(abs(x-.913)-.101,max(-y,y-.35*open)))*smoothstep(.81,1.04,x);
	float lashes = max(upper,max(wing*mix(1.,.33,close),max(root,max(tail,flick))*open));
	color = mix(color,mix(ink,warm*.62,.82*smoothstep(.73,1.19,x)),lashes);
	// 下眼線斷開中央亮面，外側兩筆順著下瞼。
	float bottom = cover(abs(y-low+.014)-(.009+.023*corner));
	float accents = smoothstep(.25,.84,x)*(1.-smoothstep(.87,1.02,x));
	float line = max(.66*accents,.16*gaussian(vec2((x+.66)/.27,0.)));
	color = mix(color,warm*.57,bottom*line*open);
	float e1 = bezier_stroke(lash_uv,vec2(.675,-.246),vec2(.738,-.34),vec2(.804,-.39),.025,.001);
	float e2 = bezier_stroke(lash_uv,vec2(.814,-.181),vec2(.917,-.273),vec2(.985,-.287),.024,.001);
	color = mix(color,ink,max(e1,e2)*.59*open);
	return color;
}


// 鼻尖和鼻翼各自轉面。正面只留一小塊底色，斜側讓鼻尖接住輪廓線。
vec3 wizard_nose(vec3 skin, vec3 form) {
	float yaw = abs(head_view_x);
	float side = smoothstep(.38,.91,yaw);
	float near = smoothstep(-.57,.22,sign(p.x)*head_view_x);
	float x = abs(p.x);
	float base_y = .138 + .005*smoothstep(.005,.020,x);
	float base = gaussian(vec2(x/.009,(p.y-base_y)/.0033));
	float wing = gaussian(vec2((x-.012)/.0052,(p.y-base_y+.0014)/.002));
	float tip = gaussian(vec2(x/.016,(p.y-.148)/.009));
	float bridge = gaussian(vec2((p.x+.006*head_view_x)/.0075,(p.y-.158)/.017));
	float plane = smoothstep(.15,.74,-form.y)*tip;
	float edge = smoothstep(.12,.62,yaw)*(1.-smoothstep(.81,.98,yaw));
	float shade = .265*base+.21*plane+(.10+.076*side)*near*wing+.23*edge*bridge;
	vec3 col = mix(skin,vec3(.677,.363,.337),shade);
	float glint = gaussian(vec2(p.x/.0055,(p.y-.156)/.009));
	return mix(col,vec3(1.,.977,.902),(.50-.28*side)*glint+.069*bridge);
}

// 微笑、抿嘴和吐氣都從同一條唇縫過渡。嘴角先提起，中央仍留窄縫。
vec3 wizard_lips(vec3 skin, float intent, float angle, float part) {
	float turn = smoothstep(.55,.96,abs(head_view_x));
	float side = sign(p.x);
	float up = corner_lift(side);
	float extent = FACE_UNIT*lip_shape.x*(1.-.08*turn+.17*angle);
	float u = abs(p.x)/extent;
	// 張口時唇縫會往裡折。沿口腔切面投影，可讓遠側嘴角在斜視時連回唇緣。
	float view = abs(head_view_x);
	float center = mouth_z-(.009-.004*smoothstep(.83,.98,view))*part;
	float plane = p.x*fore_axis.z-(p.z-center)*head_view_x;
	float span = extent*sqrt(max(.13,1.-.87*view*view));
	float opened = smoothstep(.21,.89,part)*smoothstep(.36,.72,view);
	float near_lip = smoothstep(.0,.013,p.x*head_view_x);
	u = mix(u,abs(plane)/span,opened*(1.-.40*near_lip));
	float bend = smoothstep(.12,1.06,u);
	// 開口中央上唇升 28%，下唇降 72%。圓唇時收進嘴角，保留中央的高光。
	float half_gap = FACE_UNIT*7.05*part;
	float seam = mouth_y+up*bend+.00047*exp(-25.*(u-.34)*(u-.34))-.44*half_gap*(1.-.34*bend);
	float y = p.y-seam;
	float across = 1.-smoothstep(.62,1.09,u);
	// 側面只在前緣張得最開，靠近嘴角逐漸收攏。
	float fullness = pow(max(.0,1.-u*u),.68+.27*turn-.15*lip_shape.w);
	float taper = smoothstep(-.31,.89,plane*sign(head_view_x)/span);
	float gap = half_gap*fullness*(1.-.27*turn*taper);
	float upper = gaussian(vec2(u/.86,(y-gap-.0031)/.0047));
	float lower = gaussian(vec2(u/.72,(y+gap+.0046)/.0050));
	float corner = gaussian(vec2((u-.87)/.155,y/.00245));
	float shadow = gaussian(vec2(u/.43,(y+gap+.0130)/.0036));
	vec3 col = mix(skin,vec3(.808,.355,.373),.16*upper+.165*lower+.22*corner);
	col = mix(col,vec3(.769,.468,.457),shadow*.068);
	float pad = gaussian(vec2((p.x+.003)/.010,(y+gap+.0057)/.002));
	col = mix(col,vec3(1.,.930,.839),.67*pad);
	float weight = .00111+.00074*smoothstep(.0018,.006,fwidth(p.y));
	float line = cover(abs(y)-gap-weight*(1.-.68*bend))*(1.-smoothstep(.91,1.06,u));
	float join = 1.-.24*gaussian(vec2(u/.16,0.))*(1.-turn)*(1.-part);
	float shade = (.90+.06*intent)*mix(.78+.22*across,.86,turn);
	vec3 ink = mix(vec3(.411,.206,.224),vec3(.605,.321,.319),bend);
	col = mix(col,ink,line*join*shade);
	if(part>.001) {
		float opening = cover(abs(y)-gap)*smoothstep(.0,.15,part)*across;
		vec3 inside = mix(vec3(.330,.122,.170),vec3(.705,.334,.358),smoothstep(.0002,.006,-y));
		float teeth = smoothstep(.0036,.0059,y+.002*u*u)*smoothstep(.48,.89,part)*(1.-turn);
		col = mix(col,mix(inside,vec3(.971,.892,.851),.90*teeth),opening);
	}
	return mix(col,skin,smoothstep(.083,.111,abs(p.x)));
}

// 髮緣資料使用頭部座標。前額和投影共用這個座標轉換，轉頭時不會跟著鏡頭飄。
vec2 fringe_edge(float x) {
	float sway = .08*(fringe_motion.y+.23*fringe_motion.x);
	vec2 uv = vec2(.5+(x-sway)/.348,.5);
	return textureLod(fringe_map,uv,0.).rg*.20+vec2(.18+.08*fringe_motion.z,.16);
}

void fragment() {
	orbital_relief = vec4(0.);
	fringe_depth = 0.;
	vec2 f = vec2(abs(p.x),p.y);
	float intent = max(focus,expression==1 ? 1. : 0.);
	float joy = (expression==2 ? 1. : 0.)*(1.-focus);
	// 乾淨通透暖象牙蜜桃肌＋眼下外側輕柔蜜桃腮紅
	vec3 skin = person==1 ? vec3(.964,.802,.671) : (person==2 ? vec3(.971,.947,.962) : vec3(.985,.858,.788));
	skin = mix(skin,vec3(.96,.59,.53),((person==0 ? .204 : .096)+.18*joy)*gaussian((f-vec2(.122,.166))/vec2(.058,.032)));
	// 先畫眼眶、顴骨、下顎的間接光，再疊五官。讓眼白與虹膜在背光處也保持乾淨。
	vec3 form = normalize(sculpt);
	float socket = gaussian((f-vec2(.089,.237))/vec2(.060,.039));
	float jaw = smoothstep(.09,.81,-form.y)*(1.-smoothstep(.07,.127,p.y));
	// 唇下凹處由唇線自己的短影交代，不把整段下唇當成頦底。
	if (forest_wizard) jaw *= 1.-.87*gaussian((f-vec2(.0,mouth_y-.011))/vec2(.044,.022));
	float side = smoothstep(person==0 ? .115 : .132,.205,f.x);
	skin = mix(skin,vec3(.987,.662,.58),.093*gaussian((f-vec2(.112,.173))/vec2(.046,.019)));
	skin *= mix(vec3(1.),vec3(.92,.762,.777),.46*socket+.41*side);
	float jaw_strength = face_shape==0 ? .49 : (face_shape==3 ? .29 : .12);
	skin *= mix(vec3(1.),vec3(.926,.737,.715),jaw_strength*jaw);
	if (face_shape!=0) {
		// 頦底至耳下的投影順著下顎抬升，銜接頸部背光面。
		float rear = max(0.,(.18-p.z)/.18);
		float edge_y = face_shape==1 ? .025+.042*rear+.073*rear*rear : .026+.010*rear+.084*rear*rear;
		if (face_shape==3) edge_y = .026+.052*rear+.064*rear*rear;
		float under = 1.-smoothstep(edge_y-.010,edge_y+.007,p.y);
		vec3 shade = person==1 ? vec3(.799,.615,.535) : vec3(.855,.624,.658);
		skin *= mix(vec3(1.),shade,under*smoothstep(.12,.61,rear));
	}
	if (forest_wizard) {
		// 鼻樑和眼下留乾淨受光面，只在顴骨外側加少量暖色。
		float peach = gaussian((f-vec2(.118,.161+.010*response.x))/vec2(.043,.014));
		skin = mix(skin,vec3(.996,.864,.745),.42);
		skin = mix(skin,vec3(.942,.457,.477),(.092+.148*response.x)*peach);
		skin *= mix(vec3(1.),vec3(.932,.786,.793),.45*side+.42*jaw);
	}
	vec3 col = skin;
	if(p.z>.062) {
		// 眼線到下巴約 .184。側轉時讓遠眼沿著輪廓消失。
		vec2 e = (f-eye_region.xy)/eye_region.zw;
		float view_side = sign(p.x)*(forest_wizard ? head_view_x : dot(right_axis,VIEW));
		// 斜側讓眼頭在鼻根後保留一小段皮膚，避免睫毛和外輪廓黏連。
		float side_light = forest_wizard ? smoothstep(.61,.965,abs(head_view_x)) : 0.;
		float profile = face_shape==0 ? 0. : smoothstep(.79,.995,view_side);
		e.x -= .155*profile;
		e.y *= 1.+.095*profile;
		// 遠眼落在臉頰的彎面，眼頭往鼻側收，緩和側轉時水平壓縮。
		if (forest_wizard) {
			float far_eye = smoothstep(.18,.78,-view_side);
			float profile_turn = smoothstep(.682,.84,-view_side);
			float near_eye = smoothstep(.14,.67,view_side);
			float side_turn = smoothstep(.735,.994,view_side);
			e.x *= 1.-.043*side_turn;
			e.y *= 1.+.048*side_turn;
			// 背向鏡頭的一眼沿眉弓向鼻樑靠攏，在輪廓內收窄。
			e.x = (e.x+.214*far_eye-.044*near_eye)*(1.+.105*near_eye-.038*far_eye);
			e.x = (e.x-1.06*profile_turn)*(1.+.34*profile_turn);
			e.y *= 1.+.105*far_eye+.22*profile_turn;
		}
		float eye_visibility = forest_wizard ? smoothstep(-.815,-.761,view_side) : smoothstep(-.916,-.793,view_side);
		if(abs(e.x)<1.54 && abs(e.y)<1.70) {
			vec3 eyes;
			if (forest_wizard) {
				vec4 relief;
				float small = 1.-smoothstep(3.,12.,eye_span*VIEWPORT_SIZE.y);
				eyes = wizard_eye(skin,e,sign(p.x),intent,head_view_x,small,relief);
				orbital_relief = relief*eye_visibility;
			} else {
				eyes = eye(skin,e,sign(p.x),intent,joy);
			}
			col = mix(skin,eyes,eye_visibility);
		}
		// 眉首略低於眉峰，保留眉眼之間的留白。
		vec3 brow_col = vec3(.40,.34,.44);
		if(hair_tone==1) brow_col = vec3(.49,.23,.18);
		else if(hair_tone==3) brow_col = vec3(.167,.091,.149);
		else if(hair_tone==2) brow_col = vec3(.20,.21,.34);
		float raise = person==2 ? .024 : 0.;
		vec2 ba = vec2(.037,.256-.014*intent+.006*joy-raise*.21);
		vec2 bb = vec2(.093,.278-.004*intent+.009*joy+raise*.22);
		vec2 bc = vec2(.151,.253+.010*intent+.006*joy+raise);
		if (forest_wizard) {
			float lift = .004*feeling.x*sign(p.x)+.024*feeling.y;
			ba = vec2(.039,.243-.010*intent-.002*blink+.83*lift+.006*response.x);
			bb = vec2(.094,.261+.003*intent+1.52*lift+.011*response.x);
			bc = vec2(.143,.245+.004*intent+.82*lift-.003*response.x);
		}
		float brow = bezier_stroke(f,ba,bb,bc,forest_wizard ? .00385 : .0034,.00026)*smoothstep(.036,.044,f.x);
		if (forest_wizard) brow *= .89*smoothstep(.038,.064,f.x);
		col = mix(col,person==2 ? vec3(.118,.103,.208) : brow_col,brow*.96*eye_visibility);
		if (forest_wizard && face_shape==3) {
			col = wizard_nose(col,form);
		} else {
			// 鼻尖的明暗靠實際法線，鼻翼下方僅留柔和的接觸影。
			float bridge = gaussian(vec2(p.x/.018,(p.y-.164)/.031));
			float base = gaussian(vec2(p.x/.009,(p.y-.135)/.004));
			float plane = smoothstep(.21,.79,abs(form.x))*bridge;
			float ridge = gaussian(vec2((p.x-.001)/.005,(p.y-.155)/.011));
			float glow = gaussian(vec2((p.x+.001)/.0045,(p.y-.147)/.004));
			float nose_fold = bezier_stroke(p.xy,vec2(-.004,.166),vec2(-.006,.146),vec2(-.001,.138),.0001,.00125);
			col = mix(col,vec3(.628,.363,.375),nose_fold*(person==2 ? .33 : (person==1 ? .12 : (forest_wizard ? .043 : .21)))*(1.-profile));
			col = mix(col,vec3(.735,.402,.354),(person==0 ? 1. : .55)*(.224*base+.190*bridge*smoothstep(.12,.84,-form.y)+.22*plane));
			col = mix(col,vec3(1.,.976,.885),(person==1 ? .074 : .28)*glow+(person==0 ? .11 : .024)*ridge);
			if (face_shape==3) {
				// 讓鼻翼邊緣接住環境光，鼻底只留淡影，斜視時收掉遠側。
				float near_side = mix(smoothstep(-.60,-.05,view_side),smoothstep(.0,.68,view_side),side_light);
				float ala = gaussian((f-vec2(.015,.138))/vec2(.007,.0055));
				float recess = gaussian((f-vec2(.011,.130+.16*f.x))/vec2(.0065,.0028));
				col = mix(col,vec3(.704,.383,.357),near_side*(.16+.12*profile)*recess);
				col = mix(col,vec3(1.,.952,.843),near_side*.16*ala);
			}
		}
		// 口裂與下唇共用一條基準線，自然表情保持嘴角水平。
		float smile = person==0 ? 0. : (person==1 ? .0025 : .0057);
		if (forest_wizard) {
			col = wizard_lips(col,intent,profile,release);
		} else if(joy>.001) {
			float m_half = .032*joy+.004;
			vec2 lip = vec2(f.x/m_half,p.y);
			float arc = mouth_y+.008*joy*lip.x*lip.x;
			float inner = arc-p.y;
			inner = cover(max(-inner,inner-.025*joy*(1.-lip.x*lip.x)));
			vec3 oral = mix(vec3(.56,.20,.25),vec3(.95,.46,.49),smoothstep(.009,.020,arc-p.y));
			col = mix(col,mix(oral,vec3(1.,.975,.93),smoothstep(-.007,-.004,p.y-arc)),inner);
			float top_l = bezier_stroke(f,vec2(.0,mouth_y),vec2(.017,mouth_y+.001),vec2(m_half,arc+.001),.0015,.0004);
			col = mix(col,vec3(.58,.29,.30),top_l*.78);
		} else {
			vec2 lip_xy = vec2(f.x/((1.+.64*profile-.35*side_light)*(face_shape==3 ? 1.135 : 1.)),p.y);
			float peaks = 0.;
			if(face_shape==3) {
				peaks = gaussian(vec2((f.x-.012)/.0075,0.));
				lip_xy.y -= .00125*peaks;
			}
			float mouth = bezier_stroke(lip_xy,vec2(.0,mouth_y),vec2(.014,mouth_y+(person==1 ? .0001 : .00065)-.0012*intent),vec2(person==0 ? .029 : .031,mouth_y+smile-.0018*intent),.00155,.00047);
			if(face_shape==3) mouth *= .93-.22*gaussian(vec2(f.x/.010,0.));
			float lip_glow = gaussian(vec2(f.x/.023,(p.y-mouth_y+.002)/.005));
			if(face_shape==3) {
				float lower = gaussian(vec2(f.x/.020,(p.y-mouth_y+.007)/.006));
				float cupid = gaussian(vec2(f.x/.025,(p.y-mouth_y-.003-.003*peaks)/.005));
				float corner = gaussian((f-vec2(.032,mouth_y))/vec2(.004,.002));
				col = mix(col,vec3(.84,.362,.394),.32*lower+.28*cupid+.20*corner);
				col = mix(col,vec3(1.,.914,.851),.54*gaussian(vec2(f.x/.011,(p.y-mouth_y+.0056)/.0023)));
			}
			col = mix(col,vec3(.89,.498,.52),lip_glow*.315);
			col = mix(col,vec3(1.,.867,.832),(person==0 ? .36 : .15)*gaussian(vec2((p.x+.004)/.007,(p.y-mouth_y+.005)/.0018)));
			col = mix(col,person==1 ? vec3(.48,.212,.149) : vec3(.532,.252,.319),mouth*(person==0 ? .8 : mix(person==1 ? .68 : .50,.84,profile)));
		}
		// 柔和微小唇下影
		float chin_dot = gaussian(vec2(f.x/.012,(p.y-mouth_y+.0145+.020*joy)/.0036));
		if (!forest_wizard) col = mix(col,vec3(.75,.431,.43),chin_dot*(person==0 ? .163 : .075));
	}
	// 三種髮型在額頭上留下不同的投影，跟著頭部轉動。眼角的遮蔽比額上淡。
	if(p.z>.065) {
		float line = .274+.034*cos(18.*p.x)-.058*smoothstep(.114,.214,f.x);
		float strand = stroke(p.xy,vec2(.004,.311),vec2(.007,.221),.031,.001);
		if(person==1) {
			line = min(.193+f.x*.72,.237+.003*cos(f.x*100.));
			strand = 0.;
		} else if(person==2) {
			line = .141+.20*smoothstep(-.14,.069,p.x);
			// 分線下的影子順著額角轉向，眼尾留出一小段受光面。
			strand = bezier_stroke(p.xy,vec2(.052,.363),vec2(.090,.298),vec2(.140,.259),.008,.0002);
		} else if(cut==0) {
			float u = clamp((p.x+.184)/.238,0.,1.);
			line = min(.185+.155*u*u,.37-.146*smoothstep(.05,.204,p.x));
			strand = stroke(p.xy,vec2(.018,.323),vec2(-.024,.215),.033,.002);
		} else if(cut==1) {
			line = .268+.041*cos(21.*p.x+.37)-.044*smoothstep(.105,.195,f.x);
			strand = stroke(p.xy,vec2(.016,.319),vec2(-.026,.229),.034,.002);
		}
		float fringe = smoothstep(-.006,.01,p.y-line);
		float temple = smoothstep(.132,.189,f.x)*smoothstep(.090,.24,p.y);
		float shade = max(temple,max(strand,fringe)*smoothstep(person==2 ? .119 : .166,.259,p.y));
		if (forest_wizard) {
			// 鬢角與髮根間隙的遮光只留薄薄一層，方向光的投影在 light() 另算。
			shade = .82*temple;
			if (p.y>.203 && f.x<.174) {
				vec2 hair = fringe_edge(p.x);
				fringe_depth = clamp(hair.y-p.z,.0,.069);
				float contact = smoothstep(-.017-.12*fringe_depth,.006,p.y-hair.x);
				float forehead = smoothstep(.207,.244,p.y)*(1.-smoothstep(.154,.174,f.x));
				shade = max(shade,forehead*(.23+.45*contact));
			}
		}
		col *= mix(vec3(1.),vec3(.92,.681,.71),.58*shade);
	}
	vec3 pigment = pow(max(col,vec3(0.)),vec3(2.2));
	ALBEDO = pigment*.412;
	EMISSION = pigment*vec3(.392,.346,.353);
	if (forest_wizard) {
		// 減少恆定的暖色補光，讓月色落在皮膚上，保留眼白與虹膜的對比。
		float eyes = gaussian((f-eye_region.xy)/vec2(.050,.023))*smoothstep(.077,.13,p.z);
		ALBEDO = pigment*.357;
		EMISSION = pigment*mix(vec3(.247,.229,.248),vec3(.326,.299,.332),eyes);
	}
	ROUGHNESS = 1.;
}

void light() {
	// 頭部方向決定大面積的明暗，曲面法線只控制眉弓、鼻樑和頰面等小範圍的轉折。
	vec3 sun = vec3(dot(right_axis,LIGHT),dot(up_axis,LIGHT),dot(fore_axis,LIGHT));
	vec3 form = normalize(sculpt);
	float facing = dot(form,sun);
	float central = (1.-smoothstep(.016,.057,abs(p.x)))*smoothstep(.072,.10,p.y)*(1.-smoothstep(.158,.228,p.y));
	facing = mix(facing,sun.z,.40*central);
	// 唇周以大塊頰面承光，圓頦的鼻翼和嘴唇保留局部起伏。
	if (face_shape!=0) {
		float fill = (1.-smoothstep(.084,.16,abs(p.x)))*(1.-smoothstep(.110,.155,p.y))*smoothstep(.022,.045,p.y);
		if (face_shape==3) {
			float lips = gaussian((p.xy-vec2(0.,mouth_y))/vec2(.035,.016));
			float wings = gaussian((vec2(abs(p.x),p.y)-vec2(.014,.137))/vec2(.014,.011));
			fill *= (.26+.74*smoothstep(.056,.086,p.y))*(1.-.38*lips-.35*wings);
			if (forest_wizard) fill = mix(fill,1.,lips*.68);
		}
		facing = mix(facing,sun.z+.75*p.x*sun.x,fill*.95);
	}
	float wrap = smoothstep(-.79,.83,facing);
	// 鼻樑迎光面亮、背光面有小片暖色陰影，隨主光方向換邊。
	float nasal = gaussian((p.xy-vec2(0.,.158))/vec2(.020,.030));
	float nose_side = smoothstep(-.05,.37,-form.x*sun.x)*nasal;
	float d = sun.z + p.x*3.32*sun.x + .17*sun.y;
	d += .068*exp(-pow(abs(p.y-.167)/.042,2.))-.072*smoothstep(.149,.234,abs(p.x));
	float lit = smoothstep(-.173,-.074,d+.19*facing);
	float eye = gaussian((vec2(abs(p.x),p.y)-eye_region.xy)/vec2(.058,.031));
	float bounce = mix(person==0 ? .49 : .702,.963,wrap);
	vec3 shade = mix(vec3(.496,.342,.386),vec3(.938,.903,.871),lit);
	if (forest_wizard) {
		// 明暗分界沿眉弓轉進眼窩，到了顴骨略向前，繞過鼻尖再收回頦底。
		float cheek = gaussian((vec2(abs(p.x),p.y)-vec2(.10,.152))/vec2(.080,.035));
		float chin = 1.-smoothstep(.028,.094,p.y);
		float turn = sun.z+.132*sun.y+sun.x*p.x*(4.76-.92*eye);
		float boundary = turn+.14*facing+.083*cheek-.059*eye-.128*chin;
		boundary += .135*gaussian(vec2(p.x/.036,(p.y-.154)/.024));
		lit = smoothstep(-.052,-.012,boundary);
		shade = mix(vec3(.378,.244,.341),vec3(.863,.823,.796),lit);
		bounce = mix(.87,.96,wrap);
		// 鼻側陰影朝背光面偏移，鼻底的小轉折在正面也保留。
		float nose = gaussian((p.xy-vec2(-.012*sun.x,.139-.009*sun.y))/vec2(.012,.006));
		nose_side = nose_side*.87 + .71*nose*smoothstep(-.32,.52,sun.z+.42*sun.y);
		if (LIGHT_IS_DIRECTIONAL && face_shape==3) {
			// 小片迎光面沿主光移動；背光時靠鼻底的短影保留鼻尖輪廓。
			float facet = abs(p.x-.004*sun.x)/.006+abs(p.y-.156-.004*sun.y)/.010;
			shade += vec3(.42,.38,.32)*(1.-smoothstep(.78,1.,facet))*smoothstep(-.50,.12,sun.z+.45*sun.y);
		}
		if (LIGHT_IS_DIRECTIONAL && fringe_depth>0.) {
			// 由皮膚往主光取樣髮緣，限制低角度下影子的伸長，避免眼球被染暗。
			vec2 offset = sun.xy*fringe_depth/(.90+max(.0,sun.z));
			vec2 edge = fringe_edge(p.x+offset.x);
			float penumbra = .002+.053*fringe_depth;
			float projected = smoothstep(-penumbra,penumbra,p.y+offset.y-edge.x);
			float mask = smoothstep(.208,.242,p.y)*(1.-smoothstep(.149,.174,abs(p.x)));
			float cast = projected*mask*smoothstep(-.42,.35,sun.z+.34*sun.y);
			shade *= mix(vec3(1.),vec3(.52,.34,.46),cast);
		}
		// 轉頭時凹面朝鼻樑收，眉骨、眼皮與下瞼迎光。眼球兩側逐漸轉背光。
		float lateral = sign(p.x)*sun.x;
		float inner_light = smoothstep(-.64,.61,sun.z-.80*sun.y+.76*lateral);
		float ledge = smoothstep(-.39,.79,sun.z+.89*sun.y+.41*lateral);
		shade *= 1.-orbital_relief.x*mix(vec3(.29,.457,.417),vec3(.03,.09,.08),inner_light);
		shade *= 1.+.32*ledge*orbital_relief.y+.42*dot(sun.xy,orbital_relief.zw);
	}
	shade *= mix(bounce,.91,eye);
	shade *= mix(vec3(1.),vec3(.65,.45,.45),nose_side);
	if (!LIGHT_IS_DIRECTIONAL) shade *= .47*smoothstep(-.38,.78,facing);
	DIFFUSE_LIGHT += LIGHT_COLOR/PI*ATTENUATION*shade;
	if (LIGHT_IS_DIRECTIONAL) {
		float rim = smoothstep(.72,.96,1.-abs(dot(NORMAL,VIEW)));
		// 逆光留在外頰。唇縫和鼻翼的凹面即使正切鏡頭也不該泛白。
		if (forest_wizard) rim *= 1.-smoothstep(.15,.19,p.z)*(1.-smoothstep(.04,.074,abs(p.x)))*(1.-smoothstep(.16,.19,p.y));
		SPECULAR_LIGHT += LIGHT_COLOR/PI*ATTENUATION*vec3(.963,.795,.709)*rim*(person==0 ? .087 : .034)*wrap;
	}
}
