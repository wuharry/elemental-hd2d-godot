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
	// 在像素格上取樣兩股不同速度的亮帶，外緣逐段破碎，保留連續瞄準軸。
	float along = floor((local_position.z + 0.5) * beam_length * 32.0) / 32.0;
	float time = floor(TIME * 30.0) / 30.0;
	float flux = sin(along * 7.3 - time * 27.0 + 0.74 * sin(along * 13.0 - time * 12.0));
	float pulse = smoothstep(-0.35, 1.0, flux);
	float edge = min(abs(local_position.x), abs(local_position.y));
	float core = 1.0 - smoothstep(0.03, 0.21 + 0.15 * pulse, edge);
	if (edge > 0.4 + 0.12 * flux) {
		discard;
	}
	vec3 c = tint.rgb * (0.68 + 0.42 * pulse);
	ALBEDO = c * (1.0 + 0.72 * core) + 0.25 * max(max(c.r, c.g), c.b) * core;
}
