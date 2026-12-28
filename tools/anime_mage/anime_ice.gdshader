shader_type spatial;
render_mode specular_disabled, shadows_disabled;
#include "res://tools/anime_mage/anime_light.gdshaderinc"
// 冰晶：一面一個顏色，稜線發白，斜面上兩道反光。頂點色 R、G 是到左右稜線的距離。
uniform float lean = .72;
varying vec2 side;
varying float rise;

void vertex() {
	side = COLOR.rg;
	rise = UV.y;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float facet = dot(n,normalize(vec3(-.45,.50,.74)));
	vec3 paint = mix(vec3(.430,.740,.930),vec3(.640,.890,.975),step(.38,facet));
	paint = mix(paint,vec3(.850,.980,1.),step(.80,facet));
	paint = mix(paint*vec3(.80,.90,.97),paint,smoothstep(0.,.45,rise));
	float across = min(side.x,side.y);
	float line = 1.-smoothstep(.060,.060+max(fwidth(across)*1.4,.01),across);
	line = max(line,1.-smoothstep(.012,.012+max(fwidth(rise)*1.4,.004),abs(rise-.62)));
	// 斜斜兩道反光，寬的一道、細的一道。
	float slant = side.x*.42-rise+.30;
	float sheen = step(abs(slant),.050)+step(abs(slant+.105),.018);
	paint = mix(paint,vec3(.960,1.,1.),max(line*.85,sheen*.60*step(.25,facet)));
	vec3 ratio;
	cel(paint,paint*vec3(.60,.78,.94),ALBEDO,EMISSION,ratio);
	dusk = ratio;
	shelter = 0.;
	ROUGHNESS = 1.;
}

void light() {
	vec3 power = LIGHT_COLOR/PI*ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = smoothstep(-.03,.03,dot(NORMAL,key_light(LIGHT,VIEW,lean))-.10);
		DIFFUSE_LIGHT += power*mix(dusk,vec3(1.),lit);
	} else {
		float lit = smoothstep(-.04,.10,dot(NORMAL,key_light(LIGHT,VIEW,.25)));
		DIFFUSE_LIGHT += min(power,vec3(1.6))*(.20+.50*lit);
	}
}
