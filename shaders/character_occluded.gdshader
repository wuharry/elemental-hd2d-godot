shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_test_inverted, depth_draw_always;
// 主角被牆、屋頂或岩壁擋住時，在遮擋物上畫出像素輪廓：外圈亮、內圈暗，雪地與夜晚都分得出來。
// 內部用棋盤像素透出角色原色，看得出面向。身體過半被擋才顯示，路過燈柱或踩進草叢不會閃。
// 做法參考 Return7-T/hd2d-world-builder 的 occluded_silhouette（MIT）：拿紙片深度比對場景深度。
// 這裡改成逐像素格描邊、反向深度測試，並寫回角色深度，輪廓才不會被前景景深糊掉。

#include "res://shaders/character_billboard.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
// 圖集的欄列數。取樣不跨格，隔壁動作的像素才不會漏進來。
uniform vec2 frames = vec2(1.0);
uniform vec3 line_color : source_color = vec3(0.80, 0.93, 1.0);
uniform vec3 shade_color : source_color = vec3(0.07, 0.08, 0.16);
// 內部透出原色的亮度，0 = 只留輪廓。
uniform float fill = 0.6;
// 遮擋物要比角色近這麼多公尺才算擋住。
uniform float min_gap = 0.15;
// 身上 3×3 個取樣點，至少這麼多點被擋住才顯示。草叢只擋得到最下面三點。
uniform int min_hidden = 5;
global uniform float water_reflection_y;

varying flat vec3 v_origin;
varying flat vec3 v_right;
varying flat vec3 v_up;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * character_billboard(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
	v_origin = MODELVIEW_MATRIX[3].xyz;
	v_right = MODELVIEW_MATRIX[0].xyz;
	v_up = MODELVIEW_MATRIX[1].xyz;
}

float view_distance(float depth, vec2 uv, mat4 inv_projection) {
	vec4 view = inv_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return -view.z / view.w;
}

bool covered(vec3 view, mat4 projection, mat4 inv_projection) {
	vec4 clip = projection * vec4(view, 1.0);
	vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
	return -view.z - view_distance(texture(depth_tex, uv).r, uv, inv_projection) > min_gap;
}

bool body(vec2 texel, vec2 size, vec2 cell) {
	vec2 uv = (texel + 0.5) / size;
	return floor(uv * frames) == cell && texture(albedo_tex, uv).a >= 0.5;
}

// 往四個方向走 steps 格就離開身體，代表這一格貼著輪廓。
bool near_edge(vec2 texel, float steps, vec2 size, vec2 cell) {
	return !body(texel + vec2(steps, 0.0), size, cell)
		|| !body(texel - vec2(steps, 0.0), size, cell)
		|| !body(texel + vec2(0.0, steps), size, cell)
		|| !body(texel - vec2(0.0, steps), size, cell);
}

void fragment() {
	// 水面的鏡像鏡頭在水下，倒影裡不描邊。
	if (INV_VIEW_MATRIX[3].y < water_reflection_y) {
		discard;
	}
	vec2 size = vec2(textureSize(albedo_tex, 0));
	vec2 texel = floor(UV * size);
	vec2 cell = floor(UV * frames);
	if (!body(texel, size, cell)) {
		discard;
	}
	if (!covered(VERTEX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX)) {
		discard;
	}
	int hidden = 0;
	for (int y = 0; y < 3; y++) {
		for (int x = -1; x <= 1; x++) {
			vec3 point = v_origin + v_right * float(x) * 0.35 + v_up * (0.2 + float(y) * 0.6);
			hidden += covered(point, PROJECTION_MATRIX, INV_PROJECTION_MATRIX) ? 1 : 0;
		}
	}
	if (hidden < min_hidden) {
		discard;
	}
	if (near_edge(texel, 1.0, size, cell)) {
		ALBEDO = line_color;
	} else if (near_edge(texel, 2.0, size, cell)) {
		ALBEDO = shade_color;
	} else if (fill > 0.0 && mod(texel.x + texel.y, 2.0) < 0.5) {
		ALBEDO = texture(albedo_tex, UV).rgb * fill;
	} else {
		discard;
	}
}
