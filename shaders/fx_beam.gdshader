shader_type spatial;
render_mode unshaded, shadows_disabled;
// 光束與電弧線段：單位方塊沿 Z 拉長。外層保留元素色，中線輸出 HDR 亮芯。
// 淡出靠 CPU 逐幀收細，加上螢幕 2 px 格的抖動鏤空，不做半透明混色。

varying vec3 local_position;
varying vec4 tint;
varying float beam_length;

void vertex() {
	local_position = VERTEX;
	tint = COLOR;
	beam_length = length(MODEL_MATRIX[2].xyz);
}

float bayer(vec2 c) {
	const float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	int x = int(mod(c.x, 4.0));
	int y = int(mod(c.y, 4.0));
	return (m[y * 4 + x] + 0.5) / 16.0;
}

void fragment() {
	if (tint.a <= bayer(floor(FRAGCOORD.xy * 0.5)) * 0.999) {
		discard;
	}
	float edge = min(abs(local_position.x), abs(local_position.y));
	float core = 1.0 - smoothstep(0.1, 0.4, edge);
	// 能量沿光束流動：每 1/8 公尺一格的明暗帶，逐格前進。
	float band = step(0.5, fract(floor(local_position.z * beam_length * 8.0) * 0.25 - floor(TIME * 16.0) * 0.25));
	vec3 c = tint.rgb * mix(0.82, 1.0, band);
	ALBEDO = mix(c, c * 2.0 + 0.3 * max(max(c.r, c.g), c.b), core);
}
