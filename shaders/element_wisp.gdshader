shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// 捏在手上的元素小靈：9×9 像素圖，欄位 = 元素 ID。
// 刻意不輸出 HDR：亮度留在 1 以下，不觸發 glow，也不打光到場景上。
// 動態只有逐格的小動作：火與蒸汽類上半部左右擺一格、偶爾掃過一道高光、出現時白閃一下。

uniform sampler2D atlas : source_color, filter_nearest;
instance uniform float cell = 0.0;
instance uniform float flash = 0.0;
instance uniform float phase = 0.0;
instance uniform float sway = 0.0;
// a > 0 時整片畫成單色小方塊，給拖在後面的殘影用。
instance uniform vec4 solid : source_color = vec4(0.0);

varying vec2 uv;

void vertex() {
	uv = UV;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(INV_VIEW_MATRIX[0].xyz) * s, 0.0),
		vec4(normalize(INV_VIEW_MATRIX[1].xyz) * s, 0.0),
		vec4(normalize(INV_VIEW_MATRIX[2].xyz) * s, 0.0),
		MODEL_MATRIX[3]);
}

void fragment() {
	if (solid.a > 0.0) {
		ALBEDO = solid.rgb;
	} else {
		vec2 px = floor(uv * 9.0);
		float frame = floor(TIME * 7.0 + phase * 5.0);
		if (sway > 0.5 && px.y < 4.0) {
			float wave = sin(frame * 1.9 + px.y * 1.3);
			px.x += wave > 0.6 ? 1.0 : (wave < -0.6 ? -1.0 : 0.0);
		}
		if (px.x < 0.0 || px.x > 8.0) {
			discard;
		}
		vec4 c = texelFetch(atlas, ivec2(int(cell) * 9 + int(px.x), int(px.y)), 0);
		if (c.a < 0.5) {
			discard;
		}
		float lum = dot(c.rgb, vec3(0.3, 0.6, 0.1));
		// 高光每 2.4 秒沿對角掃過一次，只提亮本來就亮的像素，描邊不動。
		float sweep = fract(TIME * 0.42 + phase) * 3.0;
		float glint = step(abs((px.x + px.y) / 16.0 - sweep), 0.07) * step(0.12, lum);
		vec3 col = c.rgb * 0.94 + glint * 0.22 * (1.0 - c.rgb);
		ALBEDO = mix(col, vec3(1.0), flash * step(0.05, lum));
	}
}
