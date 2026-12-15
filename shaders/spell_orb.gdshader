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
	// 熾核偏心，兩條捲流向外裂解，避免整顆投射物像同心色塊。
	float angle = a + r * 2.5 - frame * 0.36;
	float flow = sin(angle * 3.0 + 0.55 * sin(a * 5.0 + frame * 0.4));
	float rim = 0.70 + 0.16 * flow + 0.075 * sin(a * 7.0 - frame * 0.71);
	if (r > rim) {
		discard;
	}
	float k = length(q - vec2(-0.08, 0.07)) / rim;
	float core = 1.0 - smoothstep(0.15, 0.64, k);
	float filament = smoothstep(0.45, 0.96, flow) * smoothstep(0.22, 0.66, k);
	vec3 body = mix(primary_color.rgb * 1.3, accent_color.rgb * 2.0, filament);
	ALBEDO = mix(body, accent_color.rgb * 3.6 + vec3(0.36), core);
}
