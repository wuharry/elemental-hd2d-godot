shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// 飛行法術的頭：20×20 像素的能量團，輪廓逐格翻動，三階色帶由外到內變亮。
// 尾跡交給 SpellFx 的粒子；這裡不做半透明，硬邊像素直接寫深度。

instance uniform vec4 primary_color : source_color = vec4(1.0, 0.35, 0.12, 1.0);
instance uniform vec4 accent_color : source_color = vec4(1.0, 0.86, 0.38, 1.0);
instance uniform float effect_time = 0.0;

varying vec2 local_uv;

void vertex() {
	local_uv = UV * 2.0 - 1.0;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(INV_VIEW_MATRIX[0].xyz), 0.0),
		vec4(normalize(INV_VIEW_MATRIX[1].xyz), 0.0),
		vec4(normalize(INV_VIEW_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 q = (floor(local_uv * 10.0) + 0.5) / 10.0;
	float r = length(q);
	float a = atan(q.y, q.x);
	float frame = floor(effect_time * 14.0);
	float rim = 0.72 + 0.13 * sin(a * 3.0 + frame * 1.9) + 0.08 * sin(a * 7.0 - frame * 2.7);
	if (r > rim) {
		discard;
	}
	float k = r / rim;
	vec3 col = primary_color.rgb * 1.5;
	if (k < 0.74) {
		col = mix(primary_color.rgb, accent_color.rgb, 0.55) * 2.3;
	}
	if (k < 0.44) {
		col = accent_color.rgb * 3.4 + 0.3;
	}
	ALBEDO = col;
}
