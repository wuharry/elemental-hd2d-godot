shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, depth_draw_opaque;
#include "res://tools/tide_mage/wizard_locks.gdshaderinc"
#include "res://tools/tide_mage/wizard_mouth.gdshaderinc"

// 外輪廓的厚度取決於實際鏡頭距離，在近景限制最大值，遠景保住細線。
// 往深處讓一點，避免內側的袖口、金線等小面片塗黑原本的色塊。
uniform float weight = 1.;
uniform bool soften_features = false;
uniform float depth_bias = 1.7;
uniform vec3 ink : source_color = vec3(.09, .068, .126);
void vertex() {
	sway_locks(VERTEX,NORMAL,UV.y,COLOR.ba);
	part_lips(VERTEX);
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX,1.);
	vec3 normal = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	float depth = max(0.01,-view.z);
	float width = clamp(.0022 + depth * .00039,.00245,.010) * weight;
	view.z -= width * depth_bias;
	// 唇緣轉進口腔的部分由唇色收邊，避免背面外擴畫出第二條唇線。
	if (release>0.) {
		float inside = 1.-smoothstep(.006,.014,abs(VERTEX.y-mouth_y+.004*release));
		inside *= (1.-smoothstep(.023,.050,abs(VERTEX.x)))*smoothstep(.158,.185,VERTEX.z);
		view.z -= width*inside*release*3.;
		width *= 1.-.92*inside*release;
	}
	// 斜視時鼻尖會遮到遠側鼻翼。留住側面剪影，淡出臉內部的描邊。
	if (soften_features && VERTEX.z > .15) {
		float side = abs(normalize(MODELVIEW_MATRIX[0].xyz).z);
		float center = (1.-smoothstep(.029,.054,abs(VERTEX.x)))*smoothstep(.060,.076,VERTEX.y)*(1.-smoothstep(.151,.176,VERTEX.y));
		width *= 1.-center*(1.-smoothstep(.72,.99,side));
		// 人中尚在遠側臉頰前方時只畫頰線。接近側面才接回人中的外輪廓。
		float hollow = smoothstep(.098,.108,VERTEX.y)*(1.-smoothstep(.121,.132,VERTEX.y));
		width *= 1.-center*hollow*(1.-smoothstep(.819,.862,side));
		// 斜側時遠側眼窩仍在鼻根後面，避免鼻根在眼角內再畫一條線。
		float bridge = smoothstep(.156,.178,VERTEX.y)*(1.-smoothstep(.236,.265,VERTEX.y));
		bridge *= 1.-smoothstep(.029,.056,abs(VERTEX.x));
		width *= 1.-bridge*(1.-smoothstep(.895,.948,side));
	}
	view.xy += normal.xy * width;
	POSITION = PROJECTION_MATRIX * view;
}
void fragment(){
	ALBEDO = ink;
}
