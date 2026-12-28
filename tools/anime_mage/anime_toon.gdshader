shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#include "res://tools/anime_mage/anime_light.gdshaderinc"
// 身體和衣服。底色是一塊塊平塗，明暗只有兩階，交界俐落。
// 頂點色由 anime_dress.gd 換成動漫色票，flat 讓同一排布料維持同一個顏色，不再漸層。
// 紗衣、羽飾這類本來就染成漸層的料子把 ombre 設為 1，改用平滑過渡，不會變成一階一階的橫條。
uniform int kind = 0; // 0 布、1 皮膚、2 皮革、3 金屬、4 寶石、5 發光、6 平塗
uniform float lean = .72;
instance uniform vec4 cast_line = vec4(0.); // 上方衣物的落影：方向、高度、起伏、波數
instance uniform float ombre = 0.;
varying flat vec3 block;
varying vec3 wash;
varying vec3 p;
varying float blur;
varying float gloss;

void vertex() {
	block = COLOR.rgb;
	wash = COLOR.rgb;
	p = VERTEX;
}

float edge(float d, float w) {
	return smoothstep(-w,w,d);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	bool inside = !FRONT_FACING;
	if (dot(n,VIEW)<0.) n = -n;
	NORMAL = n;
	blur = clamp(length(fwidth(n))*.60,.012,.09);
	gloss = 0.;
	float covered = 0.;
	if (cast_line.x!=0.) {
		float wave = cast_line.z*cos(atan(p.x,p.z)*cast_line.w);
		float d = (p.y-cast_line.y-wave)*cast_line.x;
		covered = edge(d,max(.0008,fwidth(d)*.7));
	}
	vec3 dye = mix(block,wash,ombre);
	vec3 bright = dye;
	// 冷色往藍紫沉，暖色往酒紅沉，暗面保持乾淨的彩度。
	float warm = smoothstep(-.05,.30,dye.r-dye.b);
	vec3 dark = dye*mix(vec3(.60,.52,.74),vec3(.69,.50,.56),warm);
	if (kind==1) {
		bright = vec3(.990,.910,.873);
		dark = vec3(.915,.735,.720);
	} else if (kind==2) {
		// 皮革多一道寬的反光色塊，不用漸層。
		float h = dot(n,normalize(vec3(-.30,.62,.72)));
		bright = mix(dye,min(vec3(1.),dye*1.26+.055),edge(h-.90,.02));
	} else if (kind==3) {
		// 金屬依視角分成四階，細金線的上緣會有一條亮線。
		float h = n.y*.82-n.x*.36;
		float w = clamp(fwidth(h)*.7,.02,.25);
		vec3 deep = mix(vec3(.55,.56,.70),vec3(.84,.62,.46),warm);
		vec3 flash = mix(vec3(.98,.99,1.),vec3(1.,.97,.82),warm);
		vec3 tone = mix(dye*deep,dye,edge(h+.18,w));
		tone = mix(tone,mix(dye,flash,.62),edge(h-.34,w)*(1.-edge(h-.74,w)));
		bright = tone;
		dark = tone*mix(vec3(.68,.68,.80),vec3(.82,.68,.64),warm);
	} else if (kind==4) {
		float h = dot(n,normalize(vec3(-.42,.50,.76)));
		bright = mix(dye,vec3(1.,.97,.88),edge(h-.95,.012));
		dark = bright*vec3(.84,.74,.80);
	} else if (kind>=5) {
		dark = dye*.92;
	}
	if (inside && kind==0) covered = 1.;
	vec3 ratio;
	cel(bright,dark,ALBEDO,EMISSION,ratio);
	if (kind==5) EMISSION *= 2.4;
	dusk = ratio;
	shelter = covered;
	ROUGHNESS = 1.;
}

void light() {
	vec3 power = LIGHT_COLOR/PI*ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = edge(dot(NORMAL,key_light(LIGHT,VIEW,lean))-.10,blur)*(1.-shelter);
		DIFFUSE_LIGHT += power*mix(dusk,vec3(1.),lit);
		// 逆光時沿迎光側收一道窄亮邊，把人從背景裡切出來。
		float rim = smoothstep(.64,.72,1.-abs(dot(NORMAL,VIEW)))*smoothstep(.10,.35,dot(NORMAL,LIGHT));
		DIFFUSE_LIGHT += power*rim*(1.-shelter)*(kind==1 ? .16 : .42);
	} else {
		float lit = smoothstep(-.04,.10,dot(NORMAL,key_light(LIGHT,VIEW,.25)));
		DIFFUSE_LIGHT += min(power,vec3(1.6))*(.20+.50*lit);
	}
}
