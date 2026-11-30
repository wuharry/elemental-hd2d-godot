shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// 熱浪與衝擊波：把後方畫面沿徑向推開幾個像素。位移取整到螢幕 2 px 格，折射邊緣仍是硬邊像素。
// 實例色 R = 強度；INSTANCE_CUSTOM = (形狀 0 熱浪團／1 衝擊環, 生命 0–1, 亂數, 未用)。

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;

varying vec4 tint;
varying vec4 data;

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
	float amount;
	if (data.x > 0.5) {
		float ring = 0.25 + 0.65 * life;
		amount = (1.0 - smoothstep(0.0, 0.16, abs(d - ring))) * (1.0 - life);
	} else {
		float wobble = sin(q.y * 9.0 - TIME * 11.0 + data.z * 30.0) * 0.5 + 0.5;
		amount = (1.0 - smoothstep(0.2, 0.95, d)) * wobble * (1.0 - smoothstep(0.6, 1.0, life));
	}
	if (amount < 0.04 || d > 0.98) {
		discard;
	}
	vec2 dir = d > 0.001 ? q / d : vec2(0.0);
	vec2 texel = 2.0 / VIEWPORT_SIZE;
	vec2 shift = floor(dir * amount * tint.r * 7.0 + 0.5) * texel;
	// 沒有實際位移的像素不畫，避免留下一塊看得出邊界的面片。
	if (shift == vec2(0.0)) {
		discard;
	}
	ALBEDO = texture(screen_tex, clamp(SCREEN_UV + vec2(shift.x, -shift.y), vec2(0.001), vec2(0.999))).rgb;
	ALPHA = 1.0;
}
