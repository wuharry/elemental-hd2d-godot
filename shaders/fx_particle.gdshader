shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// 法術粒子：每顆是一張 32 px/公尺的像素小圖，形狀在這裡算，不取樣貼圖。
// 不用半透明混色：淡出走有序抖動的像素鏤空，保留深度、景深與硬邊。
// 實例色是線性 HDR；INSTANCE_CUSTOM = (形狀, 生命 0–1, 亂數種子, 畫面旋轉角)。

uniform bool ground = false;
// 序列幀圖集（tools/gen_fx_flipbooks.gd）：8 格 × 8 種，每格 48×48，R 是亮度階、A 是遮罩。
// 形狀編號 16–23 播放序列幀：16 火團、17 煙、18 水冠、19 冰晶、20 電弧、21 漩渦、22 爆炸、23 綻放。
uniform sampler2D flipbook : filter_nearest, repeat_disable;

varying vec4 tint;
varying vec4 data;
varying float cells;

void vertex() {
	tint = COLOR;
	data = INSTANCE_CUSTOM;
	float s = length(MODEL_MATRIX[0].xyz);
	cells = clamp(floor(s * 32.0 + 0.5), 1.0, 96.0);
	if (ground) {
		VERTEX = vec3(VERTEX.x, 0.0, -VERTEX.y);
	} else {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(normalize(INV_VIEW_MATRIX[0].xyz) * s, 0.0),
			vec4(normalize(INV_VIEW_MATRIX[1].xyz) * s, 0.0),
			vec4(normalize(INV_VIEW_MATRIX[2].xyz) * s, 0.0),
			MODEL_MATRIX[3]);
	}
}

float bayer(vec2 c) {
	const float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	int x = int(mod(c.x, 4.0));
	int y = int(mod(c.y, 4.0));
	return (m[y * 4 + x] + 0.5) / 16.0;
}

void fragment() {
	vec2 cell = floor(UV * cells);
	vec2 q = (cell + 0.5) / cells * 2.0 - 1.0;
	q.y = -q.y;
	float ang = data.w;
	vec2 r = vec2(q.x * cos(ang) + q.y * sin(ang), -q.x * sin(ang) + q.y * cos(ang));
	float life = data.y;
	float seed = data.z;
	int shape = int(data.x + 0.5);
	float d = length(r);
	float px = 2.0 / cells;
	float mask = 0.0;
	float core = 0.0;
	float shade = 0.0;

	if (shape == 24) {
		// Vapor uses a moving, broken rim. Dark flipbook outlines read as stones in a jet.
		vec2 v = r * vec2(1.05, 1.64);
		float phase = seed * 31.0 + life * 4.0;
		float fold = sin(8.0 * v.x + phase) * cos(5.0 * v.y - phase);
		float edge = length(v) + 0.12 * fold + 0.06 * sin(13.0 * v.y + phase);
		float veil = 1.0 - smoothstep(0.47, 0.84, edge);
		float rim = (1.0 - smoothstep(0.02, 0.15, abs(edge - 0.67))) * smoothstep(-0.45, 0.4, v.y);
		if ((veil * 0.98 + rim * 0.69) * tint.a <= bayer(cell + floor(seed * 16.0))) {
			discard;
		}
		ALBEDO = tint.rgb * (0.54 + 0.34 * step(0.1, fold + v.y) + rim * 0.74);
	} else if (shape >= 16) {
		// 序列幀：生命 0→1 播完 8 格。亮度階決定顏色，暗色描邊壓到接近黑，亮芯輸出 HDR，
		// 同一顆粒子裡就有明暗對比，白天的草地和夜晚都讀得出輪廓。
		vec2 t = clamp(r * 0.5 + 0.5, 0.0, 0.999);
		ivec2 texel = ivec2(int(t.x * 48.0), int((1.0 - t.y) * 48.0));
		int frame = min(int(life * 8.0), 7);
		vec4 px_data = texelFetch(flipbook, ivec2(frame * 48, (shape - 16) * 48) + texel, 0);
		if (px_data.a < 0.5 || tint.a <= bayer(cell + floor(seed * 16.0)) * 0.999) {
			discard;
		}
		float peak = max(max(tint.r, tint.g), tint.b);
		vec3 col = tint.rgb * 0.5;
		if (px_data.r < 0.37) {
			col = tint.rgb * 0.07;
		} else if (px_data.r > 0.87) {
			col = tint.rgb * 2.1 + vec3(0.55 * peak);
		} else if (px_data.r > 0.62) {
			col = tint.rgb * 1.15;
		}
		ALBEDO = col;
	} else {
	if (shape == 0) {
		// 光點：小尺寸自然變成十字或方塊
		mask = step(d, 0.9);
		core = step(d, 0.5);
	} else if (shape == 1) {
		// 四芒星
		float arm = min(abs(r.x), abs(r.y));
		float diamond = abs(r.x) + abs(r.y);
		mask = max(step(arm, px * 0.55) * step(d, 0.98), step(diamond, 0.52));
		core = step(diamond, 0.4);
	} else if (shape == 2) {
		// 拖尾水線：+x 是頭
		float t = r.x * 0.5 + 0.5;
		float w = mix(0.06, 0.4, t * t) + px * 0.3;
		mask = step(abs(r.y), w) * step(abs(r.x), 0.96);
		core = step(0.55, t) * step(abs(r.y), w * 0.5);
	} else if (shape == 3) {
		// 水滴：圓頭在 +x，尾巴往 -x 收
		float head = step(length(r - vec2(0.38, 0.0)), 0.52);
		float tail = step(r.x, 0.38) * step(abs(r.y), 0.5 * max(r.x + 0.95, 0.0) / 1.33);
		mask = max(head, tail);
		core = step(length(r - vec2(0.5, 0.2)), 0.24);
		shade = step(r.y, -0.25) * 0.35;
	} else if (shape == 4) {
		// 雲團：邊緣不規則，內部用抖動變薄
		float a = atan(r.y, r.x);
		float rad = 0.76 + 0.15 * sin(a * 3.0 + seed * 40.0) + 0.08 * sin(a * 5.0 - seed * 17.0);
		mask = d < rad ? mix(1.0, 0.5, smoothstep(0.35, 1.0, d / rad)) : 0.0;
		shade = step(q.y, -0.15 - 0.2 * sin(q.x * 3.0 + seed * 9.0)) * 0.3;
	} else if (shape == 5) {
		// 水紋與氣流：波峰只在迎光側連成弧，尾端逐格解體。
		float a = atan(r.y, r.x) + seed * 6.28;
		float crest = sin(a * 2.0 + life * 4.0) + 0.44 * sin(a * 5.0 - life * 7.0);
		float ridge = 0.75 + 0.06 * sin(a * 3.0 + life * 3.0);
		mask = step(abs(d - ridge), max(px * 0.62, 0.11 * (1.0 - life))) * smoothstep(-0.7, 0.65, crest);
		core = 0.75 * smoothstep(0.35, 1.2, crest);
	} else if (shape == 6) {
		// 葉片
		mask = step(abs(r.y), 0.44 * (1.0 - r.x * r.x));
		core = step(abs(r.y), px * 0.45) * 0.6;
		shade = step(r.y, -px * 0.5) * 0.3;
	} else if (shape == 7) {
		// 火舌：尖端朝上，逐格左右擺
		float t = clamp(q.y * 0.5 + 0.5, 0.0, 1.0);
		float w = 0.74 * pow(sin(t * 3.14159), 0.6) * (1.0 - t * 0.55);
		float frame = floor(TIME * 12.0 + seed * 16.0);
		float wob = sin(frame * 1.7 + t * 3.0 + seed * 30.0) * 0.2 * t;
		float off = abs(q.x - wob);
		mask = step(off, w) * step(0.02, t);
		core = step(off, w * 0.45) * step(t, 0.62);
	} else if (shape == 8) {
		// 菱形冰刃
		mask = step(abs(r.x) / 0.98 + abs(r.y) / 0.44, 1.0);
		core = step(0.0, r.y) * 0.55;
		shade = step(r.y, 0.0) * 0.28;
	} else if (shape == 9) {
		// 碎石：缺角方塊，左上亮右下暗
		float corner = step(1.25 + 0.35 * sin(seed * 50.0 + sign(r.x) * 2.0 + sign(r.y) * 5.0), abs(r.x) + abs(r.y));
		mask = step(max(abs(r.x), abs(r.y)), 0.82) * (1.0 - corner);
		shade = step(0.15, q.x - q.y) * 0.45;
		core = step(q.x - q.y, -0.7) * 0.3;
	} else if (shape == 10) {
		// 泡泡：細外框加一點高光
		float rim = step(d, 0.9) * step(0.9 - px * 1.25, d);
		float glint = step(length(q - vec2(-0.32, 0.32)), px * 0.62);
		mask = max(rim, glint);
		core = glint;
	} else if (shape == 11) {
		// 出手時掃過腳邊的兩股風，細端比亮端先消散。
		float a = atan(r.y, r.x) + seed * 6.28;
		float flow = sin(a * 2.0 + d * 6.0 - life * 5.0 + 0.35 * sin(a * 3.0));
		float falloff = smoothstep(0.26, 0.58, d) * (1.0 - smoothstep(0.68, 0.96, d));
		mask = smoothstep(0.42 + 0.48 * life, 1.0, flow) * falloff;
		core = step(0.94, flow) * falloff;
	} else if (shape == 12) {
		// 地面殘痕：焦痕、水漬、霜
		float a = atan(q.y, q.x);
		float rad = 0.78 + 0.14 * sin(a * 5.0 + seed * 30.0) + 0.07 * sin(a * 9.0 - seed * 11.0);
		mask = d < rad ? mix(0.95, 0.3, smoothstep(0.4, 1.0, d / rad)) : 0.0;
	} else if (shape == 13) {
		// 衝擊前緣散成長短不同的風切與飛沫，保留中央地表。
		float a = atan(r.y, r.x) + seed * 6.28;
		float crest = sin(5.0 * a + life * 2.1) + 0.42 * sin(11.0 * a - life * 3.7);
		float wake = 0.82 + 0.075 * crest - d;
		float tear = sin(a * 31.0 + sin(a * 8.0) * 3.0 + d * 5.0);
		mask = step(-px, wake) * (1.0 - smoothstep(0.01, 0.16 + 0.1 * tear, wake));
		mask *= smoothstep(-1.25, 0.15, crest + tear * 0.44 - life * 0.42);
		core = step(abs(wake), px) * 0.75;
	} else if (shape == 14) {
		// 小電弧：沿 x 的折線
		float tri = abs(fract(r.x * 1.15 + seed * 7.0) * 2.0 - 1.0) * 0.9 - 0.45;
		mask = step(abs(r.y - tri), px * 0.8) * step(abs(r.x), 0.96);
		core = 0.8;
	} else {
		// 雪花：十字加斜線
		float plus = step(min(abs(r.x), abs(r.y)), px * 0.5);
		float diag = step(abs(abs(r.x) - abs(r.y)), px * 0.5) * step(d, 0.75);
		mask = max(plus, diag) * step(d, 0.98);
		core = step(d, px * 0.8);
	}

	float alpha = tint.a * mask;
	if (alpha <= bayer(cell + floor(seed * 16.0)) * 0.999) {
		discard;
	}
	vec3 c = tint.rgb * (1.0 - shade);
	ALBEDO = mix(c, c * 1.8 + 0.18 * max(max(c.r, c.g), c.b), core);
	}
}
