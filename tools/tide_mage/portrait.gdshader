shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// person 管膚色、虹膜、眉眼和表情。face_shape 只控制臉型對應的陰影與透視。
uniform int person = 0;
uniform int face_shape = 0;
uniform float mouth_y = .096;
uniform vec4 eye_region = vec4(.0865,.210,.045,.036);
uniform int cut = 2;
uniform float blink = 0.;
uniform float focus = 0.;
uniform int expression = 0;
uniform int hair_tone = 0;
uniform vec2 glance = vec2(0.);
varying vec3 p;
varying vec3 sculpt;
varying vec3 right_axis;
varying vec3 up_axis;
varying vec3 fore_axis;

void vertex() {
	p = VERTEX;
	sculpt = NORMAL;
	right_axis = normalize(MODELVIEW_MATRIX[0].xyz);
	up_axis = normalize(MODELVIEW_MATRIX[1].xyz);
	fore_axis = normalize(MODELVIEW_MATRIX[2].xyz);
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


void fragment() {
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
	vec3 col = skin;
	if(p.z>.062) {
		// 眼線到下巴約 .184，眼距約為其 94%。側轉時讓遠眼沿著輪廓消失。
		vec2 e = (f-eye_region.xy)/eye_region.zw;
		float view_side = sign(p.x)*dot(right_axis,VIEW);
		// 斜側讓眼頭在鼻根後保留一小段皮膚，避免睫毛和外輪廓黏連。
		float profile = face_shape==0 ? 0. : smoothstep(.79,.995,view_side);
		e.x -= .155*profile;
		e.y *= 1.+.095*profile;
		float eye_visibility = smoothstep(-.916,-.793,view_side);
		if(abs(e.x)<1.54 && abs(e.y)<1.70) col = mix(skin,eye(skin,e,sign(p.x),intent,joy),eye_visibility);
		// 眉首略低於眉峰，保留眉眼之間的留白。
		vec3 brow_col = vec3(.40,.34,.44);
		if(hair_tone==1) brow_col = vec3(.49,.23,.18);
		else if(hair_tone==3) brow_col = vec3(.167,.091,.149);
		else if(hair_tone==2) brow_col = vec3(.20,.21,.34);
		float raise = person==2 ? .024 : 0.;
		vec2 ba = vec2(.037,.256-.014*intent+.006*joy-raise*.21);
		vec2 bb = vec2(.093,.278-.004*intent+.009*joy+raise*.22);
		vec2 bc = vec2(.151,.253+.010*intent+.006*joy+raise);
		float brow = bezier_stroke(f,ba,bb,bc,.0034,.00026)*smoothstep(.036,.044,f.x);
		col = mix(col,person==2 ? vec3(.118,.103,.208) : brow_col,brow*.96*eye_visibility);
		// 鼻尖的明暗靠實際法線，鼻翼下方僅留柔和的接觸影。
		float bridge = gaussian(vec2(p.x/.018,(p.y-.164)/.031));
		float base = gaussian(vec2(p.x/.009,(p.y-.135)/.004));
		float plane = smoothstep(.21,.79,abs(form.x))*bridge;
		float ridge = gaussian(vec2((p.x-.001)/.005,(p.y-.155)/.011));
		float glow = gaussian(vec2((p.x+.001)/.0045,(p.y-.147)/.004));
		float nose_fold = bezier_stroke(p.xy,vec2(-.004,.166),vec2(-.006,.146),vec2(-.001,.138),.0001,.00125);
		col = mix(col,vec3(.628,.363,.375),nose_fold*(person==2 ? .33 : (person==1 ? .12 : .21))*(1.-profile));
		col = mix(col,vec3(.735,.402,.354),(person==0 ? 1. : .55)*(.224*base+.190*bridge*smoothstep(.12,.84,-form.y)+.22*plane));
		col = mix(col,vec3(1.,.976,.885),(person==1 ? .074 : .28)*glow+(person==0 ? .11 : .024)*ridge);
		// 口裂與下唇共用一條基準線，自然表情保持嘴角水平。
		float smile = person==0 ? 0. : (person==1 ? .0025 : .0057);
		if(joy>.001) {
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
			vec2 lip_xy = vec2(f.x/((1.+.64*profile)*(face_shape==3 ? 1.135 : 1.)),p.y);
			float mouth = bezier_stroke(lip_xy,vec2(.0,mouth_y),vec2(.014,mouth_y+(person==1 ? .0001 : .00065)-.0012*intent),vec2(person==0 ? .029 : .031,mouth_y+smile-.0018*intent),.00155,.00047);
			float lip_glow = gaussian(vec2(f.x/.023,(p.y-mouth_y+.002)/.005));
			if(face_shape==3) {
				float lower = gaussian(vec2(f.x/.021,(p.y-mouth_y+.006)/.005));
				float cupid = gaussian(vec2(f.x/.028,(p.y-mouth_y-.003)/.004));
				col = mix(col,vec3(.82,.33,.365),.26*lower+.32*cupid);
			}
			col = mix(col,vec3(.89,.498,.52),lip_glow*.315);
			col = mix(col,vec3(1.,.867,.832),(person==0 ? .36 : .15)*gaussian(vec2((p.x+.004)/.007,(p.y-mouth_y+.005)/.0018)));
			col = mix(col,person==1 ? vec3(.48,.212,.149) : vec3(.532,.252,.319),mouth*(person==0 ? .8 : mix(person==1 ? .68 : .50,.84,profile)));
		}
		// 柔和微小唇下影
		float chin_dot = gaussian(vec2(f.x/.012,(p.y-mouth_y+.0145+.020*joy)/.0036));
		col = mix(col,vec3(.75,.431,.43),chin_dot*(person==0 ? .163 : .075));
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
		col *= mix(vec3(1.),vec3(.92,.681,.71),.58*shade);
	}
	vec3 pigment = pow(max(col,vec3(0.)),vec3(2.2));
	ALBEDO = pigment*.412;
	EMISSION = pigment*vec3(.392,.346,.353);
	ROUGHNESS = 1.;
}

void light() {
	// 頭部方向決定大面積的明暗，曲面法線只控制眉弓、鼻樑和頰面等小範圍的轉折。
	vec3 sun = vec3(dot(right_axis,LIGHT),dot(up_axis,LIGHT),dot(fore_axis,LIGHT));
	vec3 form = normalize(sculpt);
	float facing = dot(form,sun);
	float central = (1.-smoothstep(.016,.057,abs(p.x)))*smoothstep(.072,.10,p.y)*(1.-smoothstep(.158,.228,p.y));
	facing = mix(facing,sun.z,.40*central);
	// 唇部的細小曲折只塑造剪影。正面用大塊臉頰法線，避免每條截面在嘴邊投出橫紋。
	if (face_shape!=0) {
		float fill = (1.-smoothstep(.084,.16,abs(p.x)))*(1.-smoothstep(.110,.155,p.y))*smoothstep(.022,.045,p.y);
		if (face_shape==3) fill *= .26+.74*smoothstep(.056,.086,p.y);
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
	shade *= mix(bounce,.91,eye);
	shade *= mix(vec3(1.),vec3(.65,.45,.45),nose_side);
	if (!LIGHT_IS_DIRECTIONAL) shade *= .47*smoothstep(-.38,.78,facing);
	DIFFUSE_LIGHT += LIGHT_COLOR/PI*ATTENUATION*shade;
	if (LIGHT_IS_DIRECTIONAL) {
		float rim = smoothstep(.72,.96,1.-abs(dot(NORMAL,VIEW)));
		SPECULAR_LIGHT += LIGHT_COLOR/PI*ATTENUATION*vec3(.963,.795,.709)*rim*(person==0 ? .087 : .034)*wrap;
	}
}
