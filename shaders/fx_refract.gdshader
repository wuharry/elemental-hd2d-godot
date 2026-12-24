shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// 平滑的螢幕空間折射（BLUEPRINT 第 2 節法術例外）：熱浪與衝擊波。
// 螢幕貼圖只有不透明物，所以要比水面與火焰先畫（材質 render_priority 為負），否則會把它們蓋出缺口。
// 實例色 R = 強度；INSTANCE_CUSTOM = (0 熱浪／1 衝擊環, 生命 0–1, 亂數, 未用)。

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;

varying flat vec4 tint;
varying flat vec4 data;

void vertex() {
	tint = COLOR;
	data = INSTANCE_CUSTOM;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(INV_VIEW_MATRIX[0].xyz) * s, 0.0),
		vec4(normalize(INV_VIEW_MATRIX[1].xyz) * s, 0.0),
		vec4(normalize(INV_VIEW_MATRIX[2].xyz) * s, 0.0),
		MODEL_MATRIX[3]);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	float life = data.y;
	vec2 push;
	float shown;
	if (data.x > 0.5) {
		// 衝擊環：前緣把畫面往外推，像透鏡掃過去。
		float ring = 0.18 + 0.70 * sqrt(life);
		float x = (d - ring) / 0.13;
		push = q / max(d, 0.001) * x * exp(-x * x) * (1.0 - life);
		shown = exp(-x * x * 0.6) * (1.0 - life);
	} else {
		float phase = data.z * 40.0;
		// 熱空氣是又細又快的抖動，幅度小；太大會把柱子扭成麵條。
		push = vec2(sin(q.y * 19.0 - TIME * 13.0 + phase) + 0.6 * sin(q.y * 34.0 - TIME * 21.0 - phase),
			0.6 * cos(q.x * 15.0 + TIME * 9.0 + phase)) * 0.085;
		shown = (1.0 - smoothstep(0.25, 0.95, d)) * sin(life * PI);
	}
	vec2 shift = push * shown * tint.r * 15.0 / VIEWPORT_SIZE.y * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	ALBEDO = texture(screen_tex, clamp(SCREEN_UV + shift, vec2(0.001), vec2(0.999))).rgb;
	ALPHA = clamp(shown * 3.0, 0.0, 1.0) * (1.0 - smoothstep(0.9, 1.0, d));
}
