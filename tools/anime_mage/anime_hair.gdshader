shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "res://tools/anime_mage/anime_light.gdshaderinc"
#include "res://tools/tide_mage/wizard_locks.gdshaderinc"
// 每束頭髮只有亮面、暗面、一道側邊色塊和一兩筆髮絲，再加一圈會隨視角移動的高光。
// UV.x 為束寬方向 -1..1，UV.y 為髮根到髮尾；COLOR.b 束寬，COLOR.a 每束不同的相位。
uniform vec3 base = vec3(.222,.192,.315);
uniform vec3 shade = vec3(.132,.106,.212);
uniform vec3 deep = vec3(.085,.064,.145);
uniform vec3 shine = vec3(.600,.545,.800);
uniform vec3 tip_tint = vec3(.345,.215,.455);
uniform float ring_height = .314;
uniform float brim = .368; // 帽簷落影的高度，沒戴帽子時設到頭頂以上
instance uniform vec3 origin = vec3(0.); // 另外擺動的馬尾、長髮以自己的關節為原點，換回頭部座標
varying vec3 p;
varying vec3 crown;
varying vec3 axis_y;
varying float split; // 每束的明暗分界前後錯開

void vertex() {
	p = VERTEX+origin;
	sway_locks(VERTEX,NORMAL,UV.y,COLOR.ba);
	// 整顆頭以一個球面分明暗。垂到背後的長髮越往下越接近直立的面，不會整片落到暗部。
	float level = origin==vec3(0.) ? p.y-.255 : max(p.y-.255,-.050);
	crown = normalize(MODELVIEW_NORMAL_MATRIX*normalize(vec3(p.x,level*.80,p.z+.012)));
	axis_y = normalize(MODELVIEW_MATRIX[1].xyz);
}

float cover(float d) {
	float w = max(.0004,fwidth(d)*.65);
	return 1.-smoothstep(-w,w,d);
}

float comb(float x) {
	return 1.-abs(fract(x)*2.-1.);
}

float spike(float x) {
	return pow(comb(x),1.5);
}

// 沿著髮流的一筆，兩端收尖。
float strand(float u, float t, float center, vec2 span, float size) {
	float k = clamp((t-span.x)/(span.y-span.x),0.,1.);
	float taper = 4.*k*(1.-k);
	return cover(abs(u-center)-size*taper)*step(.02,taper);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW)<0.) n = -n;
	NORMAL = n;
	float u = UV.x;
	float t = UV.y;
	float phase = COLOR.a;
	bool lock = t>0.;
	bool inner = COLOR.r>.5;
	vec3 bright = mix(shade,deep,inner ? .55 : -.25);
	vec3 dark = deep;
	if (lock && !inner) {
		float wide = smoothstep(.16,.50,COLOR.b);
		bright = base;
		dark = shade;
		// 每束背光的一側留一條較深的色塊，再加一筆由髮尾往上收尖的髮絲。
		float turn = phase>.5 ? 1. : -1.;
		float side = cover(.60+.14*sin(3.2*t+phase*5.)-u*turn);
		bright = mix(bright,mix(base,shade,.55),side*wide);
		dark = mix(dark,mix(shade,deep,.40),side*wide);
		float line = strand(u,t,(-.24+.30*phase)*turn+.12*t,vec2(.46+.12*phase,.99),.042);
		bright = mix(bright,mix(base,shade,.80),line*wide);
		dark = mix(dark,mix(shade,deep,.70),line*wide);
		// 髮尾帶一點紫，和袍子呼應。
		float end = smoothstep(.55,1.,t)*COLOR.g;
		bright = mix(bright,tip_tint,.50*end);
		dark = mix(dark,tip_tint*.52,.45*end);
	}
	// 髮圈高光：一圈連續的亮帶，上下緣順著髮絲收成長短不一的尖角。視角抬高時整圈跟著上移。
	float around = atan(p.x,p.z);
	float ring = 0.;
	if (lock && !inner) {
		float level = p.y-(ring_height+.014*cos(around)+.075*(dot(axis_y,VIEW)-.05)+.010*(phase-.5)+.005*u);
		float size = .45+1.1*COLOR.b;
		float below = .0025+.024*spike(u*1.35*size+phase*3.1)*(.35+.65*comb(u*.8+phase*5.3))+.007*spike(u*3.1*size+phase*1.7);
		float above = .0025+.012*spike(u*1.55*size+phase*4.7+.31)+.005*spike(u*3.7*size+phase*2.3);
		ring = cover(max(level-above,-level-below));
	}
	ring *= smoothstep(.10,.24,COLOR.b)*(1.-smoothstep(.80,.97,abs(u)));
	bright = mix(bright,shine,.64*ring);
	dark = mix(dark,mix(shade,shine,.40),.62*ring);
	vec3 ratio;
	cel(bright,dark,ALBEDO,EMISSION,ratio);
	dusk = ratio;
	split = .20*(phase-.5)+.10*u*(phase>.5 ? 1. : -1.);
	shelter = smoothstep(brim-.004,brim+.004,p.y+.016*(phase-.5)+.012*u*u);
	ROUGHNESS = 1.;
}

void light() {
	vec3 power = LIGHT_COLOR/PI*ATTENUATION;
	vec3 group = normalize(mix(NORMAL,crown,.55));
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = smoothstep(-.012,.012,dot(group,key_light(LIGHT,VIEW,.62))-.14-split)*(1.-shelter);
		DIFFUSE_LIGHT += power*mix(dusk,vec3(1.),lit);
		// 太陽在背後時，迎光那側的髮緣收一道亮邊。
		float rim = smoothstep(.60,.70,1.-abs(dot(NORMAL,VIEW)))*smoothstep(.05,.30,dot(group,LIGHT));
		DIFFUSE_LIGHT += power*rim*.70*(1.-shelter);
	} else {
		float lit = smoothstep(-.02,.10,dot(group,LIGHT));
		DIFFUSE_LIGHT += min(power,vec3(1.6))*(.20+.45*lit);
	}
}
