// 法術的寫實柔邊粒子（BLUEPRINT 第 2 節法術例外）。桌機與手機版共用這份，差別在接觸淡出與水的折射。
// 混色用預乘 alpha：發光的部分直接加上去，煙塵的部分遮住後面，所以同一顆粒子能從火連續燒成煙。
// 煙吃場景裡真正的光：圖集記下六個方向的受光量，light() 依每盞燈的方位取用。
// 水的圖集只記表面朝向與厚度：背景透過它折射，亮點是場景裡真正的燈照出來的。
//
// 每顆粒子的資料塞在 MultiMesh 實例裡（SoftFx 填寫）：
//   MODEL_MATRIX[0] = 寬、高、畫面旋轉角；[1] = 固有色；[2] = 熱度、覆蓋力、侵蝕；[3] = 位置
//   COLOR = 發光色相（最大通道為 1）與不透明度
//   INSTANCE_CUSTOM = 形狀、序列幀位置（程序形狀用來放進度或翻面角）、亂數、接觸淡出距離

#include "res://shaders/fx_light.gdshaderinc"
#include "res://shaders/fx_water.gdshaderinc"

uniform sampler2D light_atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D body_atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D water_atlas : filter_linear_mipmap, repeat_disable;
#ifdef SOFT_CONTACT
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
#endif

// 和 SoftFx.Kind 同一個順序。0–3 氣體序列幀，JET 起是水的序列幀，GLOW 起用算的，SCORCH 起貼在地面。
const int TONGUE = 3;
const int JET = 4;
const int GLOW = 8;
const int EMBER = 9;
const int FLARE = 10;
const int DROP = 11;
const int LEAF = 12;
const int RUNE = 13;
const int SCORCH = 14;
const int GROUND_GLOW = 15;
const int WET = 16;
const int FROST = 17;
const int CRACK = 18;
const int GROVE = 19;
const int HAZE = 20;

varying flat vec4 hue;
varying flat vec4 data;
varying flat vec3 soot;
varying flat vec3 body;
varying flat float spin;
varying flat float mirror;
// 由 fragment() 寫、light() 讀。gloss 小於 0 是體積煙塵，其餘是有表面的東西，數值是反光強度。
varying vec4 around;
varying vec2 along_view;
varying float average;
varying float gloss;

void vertex() {
	hue = COLOR;
	data = INSTANCE_CUSTOM;
	vec3 shape = MODEL_MATRIX[0].xyz;
	soot = MODEL_MATRIX[1].xyz;
	body = MODEL_MATRIX[2].xyz;
	spin = shape.z;
	mirror = fract(data.z * 7.0) > 0.5 ? -1.0 : 1.0;
	vec2 corner = VERTEX.xy * shape.xy;
	corner = vec2(corner.x * cos(spin) - corner.y * sin(spin), corner.x * sin(spin) + corner.y * cos(spin));
	vec3 at = MODEL_MATRIX[3].xyz;
	if (int(data.x + 0.5) >= SCORCH) {
		at += vec3(corner.x, 0.0, -corner.y);
		NORMAL = VIEW_MATRIX[1].xyz;
	} else {
		// 往鏡頭前移一點，貼地的大片才不會被地面切掉下半；站在地上的水花俯視時前緣更低，要移得更多。
		bool standing = int(data.x + 0.5) == JET + 1 || int(data.x + 0.5) == JET + 3;
		at += INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y + INV_VIEW_MATRIX[2].xyz * shape.y * (standing ? 0.42 : 0.16);
		NORMAL = vec3(0.0, 0.0, 1.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

float fbm(vec2 p) {
	return 0.55 * noise(p) + 0.29 * noise(p * 2.1 + 7.3) + 0.16 * noise(p * 4.3 + 19.1);
}

float ridge(vec2 p) {
	return 1.0 - abs(noise(p) * 2.0 - 1.0);
}

// 折線狀的起伏，-0.5..0.5：石頭裂開是一段段直的，不是波浪。
float jag(float x, float lane) {
	float i = floor(x);
	return mix(hash(vec2(i, lane)), hash(vec2(i + 1.0, lane)), x - i) - 0.5;
}

float slit(float off, float wide) {
	return wide <= 0.0005 ? 0.0 : 1.0 - smoothstep(wide * 0.5, wide + 0.006, abs(off));
}

// 一個色相畫出整條火焰色階：冷的地方指數大，偏深偏純；熱的地方指數小，往白靠。
vec3 burn(float heat) {
	float h = clamp(heat, 0.0, 1.0);
	return pow(max(hue.rgb, vec3(0.002)), vec3(mix(2.5, 0.26, h))) * smoothstep(0.0, 0.92, h) * MAX_HDR;
}

vec2 cell(int row, float frame, vec2 uv) {
	return (vec2(mod(frame, 8.0), float(row) * 2.0 + floor(frame / 8.0)) + uv) / 8.0;
}

float stroke(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

void fragment() {
	int kind = int(data.x + 0.5);
	float seed = data.z;
	float heat = body.x;
	float cover = body.y;
	float erode = body.z;
	float fade = hue.a;
	if (OUTPUT_IS_SRGB) {
		// 同一個原因，火在 OpenGL 會偏紅偏暗，多給一點熱度。
		heat *= 1.45;
	}
	vec3 glow = vec3(0.0);
	vec3 tint = soot;
	float alpha = 0.0;
	around = vec4(1.0);
	along_view = vec2(1.0);
	average = 0.0;
	gloss = -1.0;
	// 水的表面：朝向（畫面右、上）、厚度、覆蓋。序列幀與水滴都先填這一份，最後一起上色。
	vec2 tilt = vec2(0.0);
	float thick = 0.0;
	float wet = 0.0;
	float wet_foot = 1.0;

#ifdef SOFT_CONTACT
	if (data.w > 0.0) {
		vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_tex, SCREEN_UV, 0.0).r, 1.0);
		fade *= smoothstep(0.0, data.w, VERTEX.z - behind.z / behind.w);
	}
#endif

	if (kind < GLOW) {
		// 流體序列幀，相鄰兩格混合。圖集邊緣留白，夾半個像素避免取到隔壁格。
		vec2 uv = vec2(mirror > 0.0 ? UV.x : 1.0 - UV.x, UV.y);
		// 慢速的低頻位移讓同一張圖的兩顆粒子不會長得一樣。
		uv += (vec2(noise(uv * 3.0 + seed * 37.0 + TIME * 1.7), noise(uv * 3.0 - seed * 53.0 - TIME * 1.4)) - 0.5) * 0.07;
		uv = clamp(uv, vec2(0.006), vec2(0.994));
		float frame = clamp(data.y, 0.0, 15.0);
		float first = floor(frame);
		float next = min(first + 1.0, 15.0);
		if (kind >= JET) {
			vec4 w = mix(texture(water_atlas, cell(kind - JET, first, uv)), texture(water_atlas, cell(kind - JET, next, uv)), frame - first);
			tilt = (w.rg * 2.0 - 1.0) * vec2(mirror, 1.0);
			thick = w.b;
			if (kind == GLOW - 1) {
				// 中心水柱只留柱子。模擬裡腳邊那圈水面會露出圓盤似的邊。
				float stem = mix(0.13, 0.035, smoothstep(4.0, 8.0, frame));
				wet_foot = (1.0 - smoothstep(stem, stem + 0.045, abs(uv.x - 0.5)) * smoothstep(0.68, 0.77, uv.y)) * (1.0 - smoothstep(0.80, 0.88, uv.y));
			}
			// 結尾從薄的地方先斷開，剩下厚的水團最後才散。
			wet = w.a * wet_foot * mix(1.0, smoothstep(erode - 0.25, erode + 0.12, thick + 0.1), step(0.001, erode));
		} else {
			vec2 uv0 = cell(kind, first, uv);
			vec2 uv1 = cell(kind, next, uv);
			vec4 sides = mix(texture(light_atlas, uv0), texture(light_atlas, uv1), frame - first);
			vec4 core = mix(texture(body_atlas, uv0), texture(body_atlas, uv1), frame - first);
			// 侵蝕從稀薄處開始吃，結尾是破碎消散，不是整片等速變淡。
			float keep = smoothstep(erode - 0.22, erode + 0.16, max(core.a, core.b) + 0.02);
			fade *= mix(1.0, keep, step(0.001, erode));
			if (kind == TONGUE) {
				// 火根淡進地面，不露出一坨圓底。
				fade *= smoothstep(0.86, 0.74, uv.y);
			}
			around = sides;
			along_view = core.rg;
			average = dot(sides, vec4(0.17)) + dot(core.rg, vec2(0.16));
			// 煙霧的熱度是自己帶的微光：寒霧、水霧在暖色燈下才不會變成塵土。
			glow = kind == TONGUE - 2 ? hue.rgb * heat * core.a * cover : burn(core.b * heat) * core.b;
			alpha = (1.0 - (1.0 - core.a) * (1.0 - 0.75 * min(core.b * heat, 1.0))) * cover;
		}
	} else {
		vec2 q = UV * 2.0 - 1.0;
		q.y = -q.y;
		float d = length(q);
		float block = 0.0;
		if (kind == GLOW || kind == GROUND_GLOW) {
			float g = exp(-d * d * 4.2) * (1.0 - smoothstep(0.7, 1.0, d));
			glow = burn(g * heat) * g;
			block = 0.85;
		} else if (kind == EMBER) {
			// 餘燼：頭亮尾淡的短條，寬高比由速度決定，靜止時就是一顆圓點。
			float reach = length(vec2(max(abs(q.x) - 0.45, 0.0) / 0.55, q.y));
			float g = exp(-reach * reach * 5.0) * (0.35 + 0.65 * smoothstep(-0.9, 0.7, q.x));
			g *= 0.75 + 0.25 * sin(TIME * 31.0 + seed * 80.0);
			glow = burn(g * heat * 1.15) * g;
			block = 1.2;
		} else if (kind == FLARE) {
			// 命中確認的一閃：柔核加上長短不一的光芒，只出現兩三格。
			float a = atan(q.y, q.x);
			float rays = pow(abs(sin(a * 2.0 + seed * 6.0)), 26.0) + 0.55 * pow(abs(sin(a * 3.0 - seed * 11.0)), 34.0);
			float g = exp(-d * d * 16.0) + rays * exp(-d * 4.6) * 0.8;
			g *= 1.0 - smoothstep(0.55, 1.0, d);
			glow = burn(g * heat) * min(g, 1.0);
			block = 0.8;
		} else if (kind == DROP) {
			// 水滴：頭圓尾尖，表面朝向就是球面。
			float taper = mix(0.35, 1.0, smoothstep(-1.0, 0.45, q.x));
			vec2 ball = vec2(max(abs(q.x) - 0.35, 0.0) / 0.65 * sign(q.x), q.y / taper);
			// 大顆的水球表面會晃，看起來才不是玻璃珠。
			ball += (vec2(noise(ball * 1.9 + seed * 40.0 + TIME * 7.0), noise(ball * 1.9 - seed * 40.0 - TIME * 6.0)) - 0.5) * 0.42;
			float r = length(ball);
			tilt = ball * 0.95;
			thick = 0.55 * (1.0 - r * r);
			wet = 1.0 - smoothstep(0.72, 0.98, r);
		} else if (kind == LEAF) {
			// 葉片一面飄一面翻，翻面時變窄；葉脈透光。
			float turn = cos(data.y);
			vec2 l = vec2(q.x, q.y / max(abs(turn), 0.16));
			float half_width = 0.52 * pow(max(1.0 - l.x * l.x, 0.0), 0.8) * (0.72 - 0.28 * l.x);
			float edge = half_width - abs(l.y);
			alpha = smoothstep(0.0, 0.10, edge) * cover;
			float vein = 1.0 - smoothstep(0.0, 0.07, abs(l.y)) + 0.6 * (1.0 - smoothstep(0.0, 0.12, abs(fract(l.x * 2.6 + abs(l.y) * 1.5) - 0.5)));
			float lamp = mix(0.42, 1.0, smoothstep(-0.2, 0.6, turn));
			tint = soot * lamp * alpha;
			glow = burn(heat * (0.38 + 0.34 * vein) * lamp) * alpha * 0.75;
			gloss = 0.25;
			NORMAL = normalize(vec3(0.3 * turn, 0.5, 0.8));
		} else if (kind == RUNE) {
			// 符文：一根主筆加兩三道斜筆，由亂數挑。結尾沿筆畫燒散。
			float pick = floor(seed * 64.0);
			vec2 g = q * 1.25;
			float line = stroke(g, vec2(-0.12, -0.72), vec2(-0.12, 0.72));
			line = min(line, stroke(g, vec2(-0.12, 0.70), vec2(0.46, mix(0.18, 0.62, mod(pick, 2.0)))));
			line = min(line, stroke(g, vec2(-0.12, 0.16), vec2(0.46, mix(-0.34, 0.42, mod(floor(pick / 2.0), 2.0)))));
			line = min(line, mix(stroke(g, vec2(-0.12, -0.10), vec2(-0.56, mix(-0.5, 0.36, mod(floor(pick / 8.0), 2.0)))),
				stroke(g, vec2(0.46, 0.18), vec2(0.46, -0.62)), mod(floor(pick / 4.0), 2.0)));
			float ink = exp(-line * line * 190.0) + 0.34 * exp(-line * 6.5);
			ink *= 1.0 - smoothstep(0.80, 1.0, d);
			ink *= smoothstep(erode - 0.15, erode + 0.2, noise(q * 3.4 + seed * 31.0));
			glow = burn(ink * heat) * min(ink, 1.0);
			block = 1.0;
		} else if (kind == SCORCH) {
			// 焦痕：不規則的燒黑，裂縫裡的餘火隨熱度退去。
			vec2 spot = q * 2.4 + seed * 60.0;
			float ragged = d + (fbm(spot) - 0.5) * 0.75;
			float char_mask = 1.0 - smoothstep(0.42, 0.80, ragged);
			float vein = abs(fbm(spot * 1.9 + 31.0) - 0.5);
			float ember_line = (1.0 - smoothstep(0.0, 0.055, vein)) * (1.0 - smoothstep(0.15, 0.66, ragged));
			// 外緣只有零星幾段還在悶燒，不描出一圈框線。
			float rim = smoothstep(0.38, 0.55, ragged) * (1.0 - smoothstep(0.55, 0.74, ragged)) * smoothstep(0.5, 0.75, noise(spot * 1.6 + 9.0));
			float g = max(ember_line, rim * 0.5) * (0.6 + 0.4 * noise(spot * 3.0 + TIME * 2.4));
			glow = burn(g * heat) * g;
			// 燒得深淺不一，地面的紋理要透得出來；全黑的一塊在淺色石地上像破洞。
			alpha = char_mask * mix(0.45, 0.88, smoothstep(0.3, 0.62, fbm(spot * 1.3 + 17.0))) * cover;
			tint = vec3(0.0);
		} else if (kind == WET) {
			// 濕痕：地面吸水變深，水膜反射燈光；邊緣隨時間往內乾掉。
			float t = data.y;
			vec2 spot = q * 2.1 + seed * 60.0;
			float ragged = d + (fbm(spot) - 0.5) * 0.85;
			float reach = mix(0.30, 0.74, smoothstep(0.0, 0.07, t)) - 0.34 * smoothstep(0.45, 1.0, t);
			float soak = 1.0 - smoothstep(reach - 0.14, reach, ragged);
			float film = 1.0 - smoothstep(reach - 0.32, reach - 0.12, ragged + (noise(spot * 2.3 + 5.0) - 0.5) * 0.3);
			alpha = soak * cover * mix(0.60, 0.92, film);
			tint = soot * film;
			// 剛落地時還有漣漪在水膜上晃。
			float wave = sin(d * 34.0 - t * 70.0) * exp(-t * 7.0) * 0.30;
			// 水面起伏要緩，太碎的話路燈一照就變成一片金色斑點。
			vec2 lean = vec2(noise(spot * 1.7 + TIME * 0.5), noise(spot * 1.7 + 13.0 - TIME * 0.5)) - 0.5;
			vec3 up = normalize(vec3(lean.x * 0.42 + q.x * wave, 1.0, lean.y * 0.42 - q.y * wave));
			NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
			gloss = film * soak * 0.35;
		} else if (kind == FROST) {
			// 結霜：中間一層細碎的白霜，外緣一根根冰羽往外爬，主枝兩側岔出斜枝；結尾由外往內融掉。
			float t = data.y;
			float reach = mix(0.12, 0.90, smoothstep(0.0, 0.10, t)) - 0.55 * smoothstep(0.66, 1.0, t);
			float fern = 0.0;
			for (int i = 0; i < 16; i++) {
				float k = float(i);
				float a = (k + 0.8 * hash(vec2(k * 3.7, seed * 91.0))) * TAU / 16.0;
				// 起點散在半路、方向各自偏一點，才不會排成一朵對稱的雪花。
				float lean = a + (hash(vec2(k * 6.1, seed * 53.0)) - 0.5) * 1.3;
				vec2 way = vec2(cos(lean), sin(lean));
				vec2 from = q - vec2(cos(a), sin(a)) * reach * mix(0.12, 0.56, hash(vec2(k * 5.3, seed * 29.0)));
				float along = dot(from, way);
				float room = reach * mix(0.24, 0.46, hash(vec2(k * 7.9, seed * 47.0))) - along;
				if (along < 0.0 || room < 0.0) {
					continue;
				}
				float side = abs(dot(from, vec2(-way.y, way.x)) + (noise(vec2(along * 4.0, k * 9.0 + seed * 20.0)) - 0.5) * 0.24 * along);
				float stem = 1.0 - smoothstep(0.002, 0.010, side);
				float rung = abs(fract((along - side * 0.62) * 27.0 + k * 0.37) - 0.5) * 2.0;
				float barb = (1.0 - smoothstep(0.14, 0.60, rung)) * (1.0 - smoothstep(room * 0.20, room * 0.55 + 0.006, side));
				fern = max(fern, max(stem, barb * 0.62) * smoothstep(0.0, 0.05, room));
			}
			vec2 spot = q * 2.6 + seed * 60.0;
			float film = 1.0 - smoothstep(reach * 0.45, reach * 0.95, d + (fbm(spot * 2.4) - 0.5) * 0.75);
			float grain = noise(q * 38.0 + seed * 50.0) * 0.6 + 0.4 * noise(q * 90.0 + seed * 20.0);
			alpha = max(fern * 0.58, film * (0.24 + 0.34 * grain)) * cover;
			tint = soot * mix(0.62, 1.0, fern) * alpha;
			float glitter = smoothstep(0.88, 0.97, noise(q * 46.0 + seed * 90.0)) * (0.5 + 0.5 * sin(TIME * 5.0 + noise(q * 23.0) * 40.0));
			glow = hue.rgb * alpha * heat * (0.14 + 0.36 * fern) + vec3(0.8, 0.95, 1.0) * glitter * film * heat * 0.8;
			gloss = 0.35 * film;
		} else if (kind == CRACK) {
			// 龜裂：折線狀的裂縫由落點放射、中途岔開，中心砸出碎坑。
			float t = data.y;
			float opened = smoothstep(0.0, 0.05, t);
			float gap = 0.0;
			for (int i = 0; i < 8; i++) {
				float k = float(i);
				float a = (k + 0.8 * hash(vec2(k * 3.7, seed * 91.0))) * TAU / 8.0;
				vec2 way = vec2(cos(a), sin(a));
				float along = dot(q, way);
				if (along < 0.0) {
					continue;
				}
				float off = dot(q, vec2(-way.y, way.x));
				float far = mix(0.45, 0.96, hash(vec2(k * 7.9, seed * 47.0)));
				float lane = k * 13.0 + seed * 70.0;
				float split = far * mix(0.25, 0.55, hash(vec2(k * 2.3, seed * 17.0)));
				float bend = jag(along * 7.0, lane) * 0.17 * smoothstep(0.0, 0.18, along);
				gap = max(gap, slit(off - bend, 0.030 * (1.0 - along / far) * opened));
				float past = along - split;
				float fork = jag(split * 7.0, lane) * 0.17 + (hash(vec2(k, seed)) > 0.5 ? 0.8 : -0.8) * past + jag(past * 9.0, lane + 5.0) * 0.07 * smoothstep(0.0, 0.1, past);
				gap = max(gap, step(0.0, past) * slit(off - fork, 0.018 * (1.0 - past / (far * 0.45)) * opened));
			}
			// 斷續的環向裂縫把放射狀的裂片隔成一塊塊。
			float turn = atan(q.y, q.x) / TAU * 11.0;
			// 換算成弦長，每一段才是直的，不會連成圓圈。
			float chord = d * cos((fract(turn) - 0.5) * TAU / 11.0);
			for (int i = 0; i < 2; i++) {
				float k = float(i);
				float arc_gap = slit(chord - 0.26 - 0.24 * k - jag(turn + 40.0, seed * 60.0 + k * 9.0) * 0.14, 0.014 * opened);
				gap = max(gap, arc_gap * step(0.42 + 0.14 * k, hash(vec2(floor(turn + 40.0), seed * 80.0 + k))));
			}
			vec2 spot = q * 5.0 + seed * 60.0;
			float pit = 1.0 - smoothstep(0.06, 0.24, d + (fbm(spot) - 0.5) * 0.30);
			alpha = clamp(gap * 0.90 + pit * 0.55, 0.0, 0.92) * cover;
			tint = soot * alpha;
			glow = burn(gap * heat * (1.0 - smoothstep(0.05, 0.55, d))) * gap;
			gloss = 0.0;
		} else if (kind == HAZE) {
			// 地面的霧：兩層雲紋各往一邊流，整團慢慢旋轉；中心濃，外緣撕成絮狀，剛好停在遮蔽半徑上。
			float t = data.y;
			float turn = TIME * 0.10 + seed * 6.0;
			vec2 p = vec2(q.x * cos(turn) - q.y * sin(turn), q.x * sin(turn) + q.y * cos(turn));
			float broad = fbm(p * 1.7 + vec2(TIME * 0.09, -TIME * 0.06) + seed * 31.0);
			float fine = fbm(p * 4.4 - vec2(TIME * 0.17, TIME * 0.11) + seed * 17.0);
			float cloud = broad * 0.62 + fine * 0.38;
			// 落成時由中心往外鋪開。
			float reach = mix(0.12, 0.93, smoothstep(0.0, 0.07, t));
			float rim = 1.0 - smoothstep(reach - 0.46, reach, d + (cloud - 0.5) * 0.46);
			alpha = rim * (0.16 + 0.84 * smoothstep(0.26, 0.70, cloud)) * cover;
			tint = soot * alpha;
			glow = hue.rgb * heat * alpha * (0.50 + 0.50 * cloud);
			gloss = 0.0;
		} else {
			// 治療範圍：兩股藤蔓般的光繞成一圈，沿圈長葉；圈就是判定半徑，不往外擴。
			float t = data.y;
			float a = atan(q.y, q.x) + TIME * 0.35;
			float weave = 0.030 * sin(a * 9.0);
			float vine = exp(-pow((d - 0.84 - weave) / 0.010, 2.0)) + exp(-pow((d - 0.84 + weave) / 0.010, 2.0));
			// 沿藤蔓互生的葉片，尖端斜著朝外或朝內。
			float slot = a * 22.0 / TAU;
			float side = mod(floor(slot), 2.0) * 2.0 - 1.0;
			vec2 leaf = vec2((fract(slot) - 0.5) * TAU / 22.0 * 0.84, (d - 0.84) * side - 0.055);
			leaf = vec2(leaf.x * 0.80 + leaf.y * 0.60, leaf.y * 0.80 - leaf.x * 0.60) / 0.072;
			float blade = smoothstep(0.0, 0.14, 0.42 * pow(max(1.0 - leaf.x * leaf.x, 0.0), 0.9) - abs(leaf.y)) * (0.55 + 0.45 * smoothstep(0.02, 0.14, abs(leaf.y)));
			float soft_ring = exp(-pow((d - 0.80) / 0.16, 2.0)) * (0.22 + 0.16 * noise(vec2(a * 6.0, TIME * 1.4)));
			float open = smoothstep(0.0, 0.20, t);
			float g = (vine * 0.40 + blade * 0.62 + soft_ring) * smoothstep(0.0, 0.4, open * 1.4 - fract(a / TAU) * 0.4);
			g += exp(-d * d * 3.0) * 0.16;
			g *= 1.0 - smoothstep(0.93, 1.0, d);
			glow = burn(g * heat) * min(g, 1.0);
			block = 1.6;
		}
		// 光也擋住一點背景。純加亮的光疊在雪地、白牆上只會是一團白，看不出元素色。
		alpha = max(alpha, min(peak(glow) * block, 0.85));
	}

	if (kind >= JET && kind < SCORCH && wet > 0.0) {
		tilt = vec2(tilt.x * cos(spin) - tilt.y * sin(spin), tilt.x * sin(spin) + tilt.y * cos(spin));
		NORMAL = normalize(vec3(tilt, sqrt(max(1.0 - dot(tilt, tilt), 0.0)) + 0.02));
		vec4 surface = water(tilt, thick, wet, cover, heat, hue.rgb, soot, SCREEN_UV, VIEWPORT_SIZE, tint);
		glow = surface.rgb;
		alpha = surface.a;
		gloss = mix(2.6, 0.9, max(cover, 1.0 - smoothstep(0.02, 0.16, thick)));
	}

	// 貼片大半是空的，先丟掉才不用替空白處算每一盞燈。
	if (max(peak(glow), alpha) * fade < 0.003) {
		discard;
	}
	ALBEDO = (gloss < 0.0 ? soot * average * cover : tint) * fade;
	EMISSION = min(glow, vec3(MAX_HDR)) * fade;
	ALPHA = clamp(alpha * fade, 0.0, 1.0);
	if (OUTPUT_IS_SRGB) {
		// OpenGL 不把太陽光交給關掉陰影的材質，塵土與水會只剩剪影，補一份固定的亮度。
		EMISSION += ALBEDO * (gloss < 0.0 ? 1.5 : 0.8);
		ALPHA = srgb_cover(ALPHA);
	}
	gloss *= fade;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	// 近距離的法術閃光很強，單盞上限避免煙被打成一片白。
	vec3 got = min(LIGHT_COLOR * ATTENUATION / PI, vec3(2.6));
	if (gloss >= 0.0) {
		float facing = dot(NORMAL, LIGHT);
		float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 90.0) * smoothstep(0.0, 0.2, facing);
		// 霜與泥就貼在自己的光源底下，不另外壓一次中央會白成一團。
		DIFFUSE_LIGHT += got * min(1.0, 1.1 / max(peak(got), 0.001)) * (0.30 + 0.70 * max(facing, 0.0));
		SPECULAR_LIGHT += min(got * shine * gloss, vec3(1.6)) * ALPHA;
	} else {
		vec3 to_light = LIGHT;
		to_light.xy = vec2(to_light.x * cos(spin) + to_light.y * sin(spin), to_light.y * cos(spin) - to_light.x * sin(spin));
		to_light.x *= mirror;
		vec3 part = to_light * to_light;
		float lit = part.x * (to_light.x > 0.0 ? around.x : around.y)
			+ part.y * (to_light.y > 0.0 ? around.z : around.w)
			+ part.z * (to_light.z > 0.0 ? along_view.x : along_view.y);
		DIFFUSE_LIGHT += got * lit / max(average, 0.02);
	}
}
