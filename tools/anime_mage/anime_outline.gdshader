shader_type spatial;
render_mode cull_front, shadows_disabled, specular_disabled, depth_draw_opaque;
#include "res://tools/anime_mage/anime_light.gdshaderinc"
#include "res://tools/tide_mage/wizard_locks.gdshaderinc"
// 外描邊。粗細隨鏡頭距離變化，近景不會過粗，遠景仍看得到輪廓。
// dye 為 1 時線色取自布料本身再壓暗，紅布配酒紅線、金邊配赭色線。
uniform float weight = 1.;
uniform float depth_bias = 1.7;
uniform vec3 ink = vec3(.20,.14,.24);
uniform float dye = 0.;
uniform bool masked = false; // 頂點色 A 控制臉上哪裡不描線
varying vec3 tone;

void vertex() {
	sway_locks(VERTEX,NORMAL,UV.y,COLOR.ba);
	vec4 view = MODELVIEW_MATRIX*vec4(VERTEX,1.);
	vec3 normal = normalize(MODELVIEW_NORMAL_MATRIX*NORMAL);
	float depth = max(.01,-view.z);
	float width = clamp(.0021+depth*.00040,.0024,.0105)*weight;
	if (masked) width *= COLOR.a;
	view.z -= width*depth_bias;
	view.xy += normal.xy*width;
	// 睫毛網格不描線，整片收到頭殼裡面。
	if (masked && COLOR.r>.5) view = MODELVIEW_MATRIX*vec4(0.,.25,0.,1.);
	POSITION = PROJECTION_MATRIX*view;
	tone = mix(ink,pow(COLOR.rgb,vec3(1.35))*vec3(.42,.34,.44),dye);
}

void fragment() {
	vec3 ratio;
	cel(tone,tone,ALBEDO,EMISSION,ratio);
	ROUGHNESS = 1.;
}

void light() {
	DIFFUSE_LIGHT += (LIGHT_IS_DIRECTIONAL ? 1. : .3)*min(LIGHT_COLOR/PI*ATTENUATION,vec3(2.6));
}
