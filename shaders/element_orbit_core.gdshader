shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// 捏在手上的動態元素核心（14×14 像素格、純程式化動畫、不取樣靜態 UI 圖示）。
// 涵蓋全部 7 種基礎元素與 12 種融合元素：跳動火苗、裂閃紫電弧、切面冰晶、流動水滴、
// 金脈浮岩、紫紅漸層奧術能量球、翡翠花葉等。亮度壓在 <= 1.55（安全低於 Mobile 2.0 上限，
// 且不致在角色身邊造成刺眼光害）。

instance uniform float element_id = 0.0;
instance uniform float flash = 0.0;
instance uniform float phase = 0.0;

varying vec2 uv;

const float GRID = 14.0;

void vertex() {
	uv = UV;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(INV_VIEW_MATRIX[0].xyz) * s, 0.0),
		vec4(normalize(INV_VIEW_MATRIX[1].xyz) * s, 0.0),
		vec4(normalize(INV_VIEW_MATRIX[2].xyz) * s, 0.0),
		MODEL_MATRIX[3]);
}

float hash11(float n) {
	return fract(sin(n * 127.1 + 311.7) * 43758.5453);
}

float seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
	return length(pa - ba * h);
}

void fragment() {
	vec2 cell = floor(UV * GRID);
	// q in [-1, 1], +y 向上
	vec2 q = (cell + 0.5) / GRID * 2.0 - 1.0;
	q.y = -q.y;
	float px = 2.0 / GRID;
	int id = int(element_id + 0.5);
	float t = TIME + phase * 3.7;
	float step_fast = floor(t * 11.0);
	float step_med = floor(t * 7.0);
	float step_slow = floor(t * 4.5);

	float mask = 0.0;
	vec3 col = vec3(1.0);
	// 墨色輪廓（只在有實心體積的元素上用，增加白天草地辨識度）
	float ink_ring = 0.0;

	if (id == 0) {
		// WATER：動態旋轉水渦核心＋飛濺小水珠（不再像靜態水滴圖示）
		float d = length(q);
		float a = atan(q.y, q.x) - t * 4.4;
		float spiral = 0.44 + 0.14 * sin(a * 2.0 + d * 4.5);
		float core = step(d, spiral);
		float crest1 = step(length(q - vec2(cos(t * 3.8), sin(t * 3.8)) * 0.66), 0.17);
		float crest2 = step(length(q - vec2(cos(t * 3.8 + 2.6), sin(t * 3.8 + 2.6)) * 0.72), 0.14);
		float body = clamp(core + crest1 + crest2, 0.0, 1.0);
		float rim = step(d, spiral + px * 0.85) * (1.0 - core);
		float foam = step(0.45, sin(a * 2.0 + d * 6.0)) * core;
		col = mix(vec3(0.08, 0.50, 0.98), vec3(0.32, 0.92, 1.24), foam);
		col = mix(col, vec3(1.24, 1.46, 1.54), clamp(step(length(q - vec2(-0.16, 0.14)), 0.16) + crest1 * 0.65, 0.0, 1.0));
		mask = body;
		ink_ring = rim * 0.75;
	} else if (id == 1) {
		// FIRE：三舌跳動小火苗（白金核 → 亮橘 → 熾紅）
		float h = clamp((q.y + 0.85) / 1.75, 0.0, 1.0);
		float sway = sin(step_fast * 1.65 + h * 4.2) * 0.24 * h;
		float side_lick = sin(step_fast * 2.3 - h * 5.5) * 0.14 * h;
		float w_main = 0.66 * pow(sin(h * 3.14159), 0.55) * (1.0 - h * 0.42);
		float main_t = step(abs(q.x - sway), w_main) * step(0.02, h) * step(h, 0.98);
		float left_t = step(abs(q.x + 0.34 - side_lick), 0.26 * (1.0 - h)) * step(0.10, h) * step(h, 0.68);
		float right_t = step(abs(q.x - 0.34 + side_lick), 0.24 * (1.0 - h)) * step(0.14, h) * step(h, 0.62);
		float flame = clamp(main_t + left_t + right_t, 0.0, 1.0);
		float core = step(length(vec2(q.x - sway * 0.45, (q.y + 0.28) * 1.15)), 0.34);
		float outer = step(abs(q.x - sway), w_main + px * 0.75) * step(0.0, h) * step(h, 1.0);
		col = mix(vec3(1.25, 0.24, 0.04), vec3(1.42, 0.76, 0.12), smoothstep(0.75, 0.18, h));
		col = mix(col, vec3(1.52, 1.42, 0.92), core);
		mask = flame;
		ink_ring = outer * (1.0 - flame) * 0.75;
	} else if (id == 2) {
		// LIGHTNING：高頻閃跳紫色電漿核＋3 道分岔小電弧
		float pulse = 0.28 + 0.08 * sin(step_fast * 2.9);
		float core = step(length(q), pulse);
		float arc = 0.0;
		for (int k = 0; k < 3; k++) {
			float fk = float(k);
			float a0 = fk * 2.094 + hash11(step_fast * 3.1 + fk * 17.0) * 1.5;
			float a1 = a0 + (hash11(step_fast * 5.7 + fk * 9.0) - 0.5) * 1.1;
			vec2 mid = vec2(cos(a0), sin(a0)) * 0.46;
			vec2 tip = vec2(cos(a1), sin(a1)) * 0.92;
			float d1 = seg_dist(q, vec2(0.0), mid);
			float d2 = seg_dist(q, mid, tip);
			arc = max(arc, step(min(d1, d2), px * 0.72));
		}
		float glow_halo = step(length(q), pulse + px * 0.85) * (1.0 - core);
		mask = clamp(core + arc + glow_halo, 0.0, 1.0);
		col = mix(vec3(0.66, 0.22, 1.38), vec3(1.18, 0.74, 1.50), arc);
		col = mix(col, vec3(1.42, 1.34, 1.52), core);
	} else if (id == 3) {
		// ICE：旋轉切面寒冰菱晶＋斜向冰面反光＋外圍霜角
		float a = t * 0.85;
		vec2 r = vec2(q.x * cos(a) + q.y * sin(a), -q.x * sin(a) + q.y * cos(a));
		float crystal = step(abs(r.x) / 0.58 + abs(r.y) / 0.86, 1.0);
		float side_sp = step(abs(r.x) / 0.82 + abs(r.y) / 0.34, 1.0);
		float body = clamp(crystal + side_sp, 0.0, 1.0);
		float rim = clamp(step(abs(r.x) / 0.70 + abs(r.y) / 0.96, 1.0)
			+ step(abs(r.x) / 0.92 + abs(r.y) / 0.44, 1.0), 0.0, 1.0);
		float facet = step(0.0, r.x + r.y * 0.6);
		float glint = step(abs(r.x - r.y - sin(t * 2.2) * 0.45), 0.14) * body;
		col = mix(vec3(0.18, 0.66, 1.05), vec3(0.55, 1.15, 1.36), facet);
		col = mix(col, vec3(1.32, 1.48, 1.52), glint);
		mask = body;
		ink_ring = rim * (1.0 - body);
	} else if (id == 4) {
		// STEAM：翻湧白銀蒸汽雲團（上浮滾動）
		float shift = sin(step_med * 1.1) * 0.1;
		float c1 = step(length(q - vec2(shift, 0.22)), 0.48);
		float c2 = step(length(q - vec2(-0.34 - shift * 0.5, -0.10)), 0.40);
		float c3 = step(length(q - vec2(0.32 - shift * 0.5, -0.06)), 0.38);
		float body = clamp(c1 + c2 + c3, 0.0, 1.0);
		float rim = clamp(step(length(q - vec2(shift, 0.22)), 0.58)
			+ step(length(q - vec2(-0.34 - shift * 0.5, -0.10)), 0.50)
			+ step(length(q - vec2(0.32 - shift * 0.5, -0.06)), 0.48), 0.0, 1.0);
		float top_lit = smoothstep(-0.4, 0.55, q.y);
		col = mix(vec3(0.62, 0.72, 0.80), vec3(1.10, 1.16, 1.22), top_lit);
		mask = body;
		ink_ring = rim * (1.0 - body);
	} else if (id == 5) {
		// EARTH：旋轉浮岩塊＋金色地脈裂紋
		float a = t * 0.65;
		vec2 r = vec2(q.x * cos(a) + q.y * sin(a), -q.x * sin(a) + q.y * cos(a));
		float rock = step(max(abs(r.x), abs(r.y)), 0.62) * step(abs(r.x) + abs(r.y), 1.02);
		float rim = step(max(abs(r.x), abs(r.y)), 0.74) * step(abs(r.x) + abs(r.y), 1.16);
		float crack = step(abs(r.x * 0.8 - r.y * 0.65 + sin(r.y * 5.0) * 0.08), 0.09) * rock;
		float pulse = 0.8 + 0.25 * sin(t * 4.5);
		float lit = step(r.x - r.y, 0.08);
		col = mix(vec3(0.42, 0.30, 0.18), vec3(0.70, 0.52, 0.32), lit);
		col = mix(col, vec3(1.42, 1.08, 0.32) * pulse, crack);
		mask = rock;
		ink_ring = rim * (1.0 - rock);
	} else if (id == 6) {
		// ARCANE：紫到紅漸層能量圓球＋雙傾斜旋轉星環（對齊祭壇規格）
		float d = length(q);
		float orb = step(d, 0.52);
		float ring_a = t * 1.4;
		vec2 rp = vec2(q.x * cos(ring_a) + q.y * sin(ring_a), (-q.x * sin(ring_a) + q.y * cos(ring_a)) * 2.1);
		float ring = step(abs(length(rp) - 0.78), 0.11);
		float grad_t = clamp(0.5 - q.y * 0.75 + sin(t * 2.4) * 0.12, 0.0, 1.0);
		vec3 violet = vec3(0.68, 0.24, 1.38);
		vec3 crimson = vec3(1.45, 0.18, 0.44);
		vec3 orb_col = mix(violet, crimson, grad_t);
		float heart = step(d, 0.22);
		orb_col = mix(orb_col, vec3(1.48, 1.12, 1.32), heart);
		vec3 ring_col = mix(crimson, violet, clamp(q.x * 0.5 + 0.5, 0.0, 1.0));
		mask = clamp(orb + ring, 0.0, 1.0);
		col = orb > 0.5 ? orb_col : ring_col;
	} else if (id == 7) {
		// LIFE：呼吸翡翠光葉＋暖金生命花芯
		float a = t * 0.9;
		float body = 0.0;
		for (int k = 0; k < 3; k++) {
			float ang = a + float(k) * 2.094;
			vec2 p = vec2(q.x * cos(ang) + q.y * sin(ang), -q.x * sin(ang) + q.y * cos(ang));
			float leaf = step(length(vec2((p.x - 0.34) * 1.15, p.y * 1.85)), 0.42);
			body = max(body, leaf);
		}
		float core = step(length(q), 0.24);
		float rim = step(length(q), 0.84) * (1.0 - body) * step(0.65, sin(atan(q.y, q.x) * 3.0 - a * 3.0));
		col = mix(vec3(0.18, 0.86, 0.42), vec3(0.56, 1.24, 0.62), smoothstep(-0.3, 0.4, q.y));
		col = mix(col, vec3(1.38, 1.46, 0.72), core);
		mask = clamp(body + core, 0.0, 1.0);
		ink_ring = rim * 0.5;
	} else if (id == 8) {
		// MIST：多層飄散淡藍迷霧絲帶
		float w1 = sin(q.x * 3.4 + t * 2.6) * 0.12;
		float b1 = step(abs(q.y - 0.30 - w1), 0.16) * step(abs(q.x), 0.76);
		float b2 = step(abs(q.y + 0.02 + w1 * 0.8), 0.18) * step(abs(q.x), 0.86);
		float b3 = step(abs(q.y + 0.34 - w1), 0.15) * step(abs(q.x), 0.68);
		mask = clamp(b1 + b2 + b3, 0.0, 1.0);
		col = mix(vec3(0.55, 0.78, 0.96), vec3(0.95, 1.12, 1.22), smoothstep(-0.4, 0.4, q.y));
	} else if (id == 9) {
		// WOOD：纏繞木藤與嫩綠葉芽
		float trunk = step(abs(q.x - sin(q.y * 3.5 + t * 2.0) * 0.14), 0.24) * step(-0.72, q.y) * step(q.y, 0.35);
		float l1 = step(length(vec2((q.x + 0.32) * 1.1, (q.y - 0.34) * 1.4)), 0.36);
		float l2 = step(length(vec2((q.x - 0.30) * 1.1, (q.y - 0.42) * 1.4)), 0.34);
		float leaves = clamp(l1 + l2, 0.0, 1.0);
		mask = clamp(trunk + leaves, 0.0, 1.0);
		col = leaves > 0.5 ? vec3(0.36, 0.98, 0.34) : vec3(0.48, 0.30, 0.14);
		float rim = step(length(q - vec2(0.0, 0.05)), 0.82) * (1.0 - mask);
		ink_ring = rim * step(length(q - vec2(0.0, 0.05)), 0.74);
	} else if (id == 10) {
		// POISON：沸騰酸綠毒球＋冒升毒泡
		float d = length(q + vec2(0.0, 0.08));
		float glob = step(d, 0.56 + 0.05 * sin(atan(q.y, q.x) * 4.0 + t * 4.0));
		float b1 = step(length(q - vec2(-0.34, fract(t * 0.75) * 0.85 - 0.05)), 0.16);
		float b2 = step(length(q - vec2(0.32, fract(t * 0.75 + 0.5) * 0.85 - 0.05)), 0.14);
		mask = clamp(glob + b1 + b2, 0.0, 1.0);
		col = mix(vec3(0.34, 0.86, 0.10), vec3(0.95, 1.40, 0.24), clamp(b1 + b2 + step(d, 0.28), 0.0, 1.0));
		ink_ring = step(d, 0.68) * (1.0 - mask);
	} else if (id == 11) {
		// LAVA：暗黑岩殼＋流動熔岩熾熱裂紋
		float a = t * 0.5;
		vec2 r = vec2(q.x * cos(a) + q.y * sin(a), -q.x * sin(a) + q.y * cos(a));
		float body = step(max(abs(r.x), abs(r.y)), 0.66) * step(abs(r.x) + abs(r.y), 1.08);
		float fissure = step(abs(r.x + sin(r.y * 4.5 + t * 2.5) * 0.22), 0.16)
			+ step(abs(r.y - cos(r.x * 4.0 - t * 2.0) * 0.22), 0.12);
		fissure = clamp(fissure, 0.0, 1.0) * body;
		col = mix(vec3(0.22, 0.11, 0.09), vec3(1.48, 0.66, 0.08), fissure);
		col = mix(col, vec3(1.52, 1.32, 0.42), fissure * step(length(r), 0.34));
		mask = body;
		ink_ring = step(max(abs(r.x), abs(r.y)), 0.78) * (1.0 - body);
	} else if (id == 12) {
		// PLASMA：高能紫粉白芯電漿球＋環繞電離弧
		float d = length(q);
		float core = step(d, 0.42 + 0.06 * sin(step_fast * 2.5));
		float ring = step(abs(d - 0.72), 0.11) * step(0.15, sin(atan(q.y, q.x) * 4.0 + t * 7.0));
		mask = clamp(core + ring, 0.0, 1.0);
		col = mix(vec3(1.22, 0.28, 1.46), vec3(1.52, 1.38, 1.54), step(d, 0.24));
	} else if (id == 13) {
		// CRYSTAL：雙簇尖銳青色折射水晶柱
		float c1 = step(abs(q.x + 0.14) / 0.40 + abs(q.y - 0.06) / 0.84, 1.0);
		float c2 = step(abs(q.x - 0.30) / 0.32 + abs(q.y + 0.14) / 0.58, 1.0);
		mask = clamp(c1 + c2, 0.0, 1.0);
		float glint = step(abs(q.x - q.y + sin(t * 2.8) * 0.4), 0.12) * mask;
		col = mix(vec3(0.18, 0.78, 0.92), vec3(0.68, 1.32, 1.40), step(0.0, q.y));
		col = mix(col, vec3(1.40, 1.52, 1.52), glint);
		ink_ring = clamp(step(abs(q.x + 0.14) / 0.50 + abs(q.y - 0.06) / 0.94, 1.0), 0.0, 1.0) * (1.0 - mask);
	} else if (id == 14) {
		// SUPERCONDUCT：超導旋轉冰藍環＋躍動電弧
		float d = length(q);
		float ring = step(abs(d - 0.58), 0.16);
		float a = step_fast * 1.9;
		vec2 dir = vec2(cos(a), sin(a));
		float zap = step(seg_dist(q, -dir * 0.56, dir * 0.56), px * 0.75);
		mask = clamp(ring + zap, 0.0, 1.0);
		col = mix(vec3(0.32, 0.68, 1.44), vec3(1.32, 1.46, 1.54), zap);
	} else if (id == 15) {
		// METAL：旋轉鍛鐵菱塊＋掃光金屬高光
		float a = t * 0.75;
		vec2 r = vec2(q.x * cos(a) + q.y * sin(a), -q.x * sin(a) + q.y * cos(a));
		float body = step(max(abs(r.x), abs(r.y)), 0.60);
		float sheen = step(abs(r.x + r.y - sin(t * 2.2) * 0.55), 0.16) * body;
		col = mix(vec3(0.46, 0.56, 0.68), vec3(0.78, 0.88, 0.98), step(r.x - r.y, 0.1));
		col = mix(col, vec3(1.32, 1.38, 1.44), sheen);
		mask = body;
		ink_ring = step(max(abs(r.x), abs(r.y)), 0.72) * (1.0 - body);
	} else if (id == 16) {
		// LIGHT：旋轉璀璨暖金星芒光核
		float a = t * 1.1;
		vec2 r = vec2(q.x * cos(a) + q.y * sin(a), -q.x * sin(a) + q.y * cos(a));
		float cross_arm = step(min(abs(r.x), abs(r.y)), 0.14) * step(length(r), 0.92);
		float core = step(abs(r.x) + abs(r.y), 0.54);
		mask = clamp(cross_arm + core, 0.0, 1.0);
		col = mix(vec3(1.44, 1.16, 0.34), vec3(1.54, 1.50, 1.24), core);
	} else if (id == 17) {
		// MAGNETISM：雙極洋紅磁核互繞＋脈動磁力弧
		float a = t * 2.6;
		vec2 p1 = vec2(cos(a), sin(a)) * 0.38;
		vec2 p2 = -p1;
		float poles = clamp(step(length(q - p1), 0.24) + step(length(q - p2), 0.24), 0.0, 1.0);
		float field_ring = step(abs(length(q) - 0.68), 0.10) * step(0.0, sin(atan(q.y, q.x) * 2.0 - a * 2.0));
		mask = clamp(poles + field_ring, 0.0, 1.0);
		col = mix(vec3(1.28, 0.22, 0.68), vec3(1.50, 0.96, 1.28), poles);
	} else {
		// MAGIC_CRYSTAL（id == 18）：浮空紫紅奧能魔晶＋外環星輝
		float body = step(abs(q.x) / 0.48 + abs(q.y) / 0.82, 1.0);
		float grad_t = clamp(0.5 - q.y * 0.65, 0.0, 1.0);
		float sparkle = step(length(q - vec2(cos(t * 2.8) * 0.65, sin(t * 2.8) * 0.55)), 0.14);
		mask = clamp(body + sparkle, 0.0, 1.0);
		col = mix(vec3(0.68, 0.28, 1.40), vec3(1.46, 0.30, 0.72), grad_t);
		col = mix(col, vec3(1.48, 1.28, 1.44), step(abs(q.x) + abs(q.y), 0.26) + sparkle);
		ink_ring = step(abs(q.x) / 0.58 + abs(q.y) / 0.92, 1.0) * (1.0 - mask);
	}

	if (mask < 0.5 && ink_ring < 0.5) {
		discard;
	}
	vec3 ink = vec3(0.08, 0.06, 0.12);
	vec3 final_col = mask >= 0.5 ? col : ink;
	// 出現或換元素時短暫白閃（壓在安全上限內）
	final_col = mix(final_col, vec3(1.48, 1.46, 1.42), flash * step(0.5, mask));
	ALBEDO = min(final_col, vec3(1.55));
}
