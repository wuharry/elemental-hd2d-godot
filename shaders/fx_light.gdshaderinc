// 柔邊法術著色器共用：雜訊、亮度，以及 OpenGL 的混色換算。

const float MAX_HDR = 1.95;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float peak(vec3 c) {
	return max(c.r, max(c.g, c.b));
}

// OpenGL 後端在 sRGB 空間混色，同樣的遮蔽會把後面壓得太黑。換成看起來相同的數值，只在 OUTPUT_IS_SRGB 時使用。
float srgb_cover(float alpha) {
	return 1.0 - pow(1.0 - alpha, 0.4545);
}
