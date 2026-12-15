shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
// 地面法術場。像素格固定 32 px／公尺（world_radius 由程式傳入），不隨場的大小縮放。
// style_id：0 熔岩（暗色岩殼＋流動的亮裂縫）、1 毒池（濁液＋冒起又破掉的泡）、
//           2 火場（焦黑地面＋忽明忽暗的餘燼裂紋）、3 法陣環（超導／磁力／治療脈衝）。

instance uniform vec4 primary_color : source_color = vec4(0.95, 0.45, 0.15, 1.0);
instance uniform vec4 accent_color : source_color = vec4(1.0, 0.85, 0.25, 1.0);
instance uniform float effect_time = 0.0;
instance uniform float fade_alpha = 1.0;
instance uniform float style_id = 0.0;
instance uniform float world_radius = 1.5;

varying vec2 local_xy;

void vertex() {
	local_xy = UV * 2.0 - 1.0;
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// 回傳 (到最近細胞心的距離, 到細胞邊界的近似距離, 細胞亂數)
vec3 cells(vec2 x, float t) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 h = hash2(n + g);
			vec2 o = 0.5 + 0.38 * sin(t + 6.2831 * h);
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = h.x;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(d1, d2 - d1, id);
}

void fragment() {
	float grid = max(world_radius * 32.0, 8.0);
	vec2 q = (floor(local_xy * grid) + 0.5) / grid;
	// 以公尺為單位的座標，花紋密度不隨場的大小改變。
	vec2 m = q * world_radius;
	float r = length(q);
	float a = atan(q.y, q.x);
	float t = effect_time;

	float wobble = (style_id < 2.5) ? (0.06 * sin(a * 5.0 + t * 1.3) + 0.035 * cos(a * 9.0 - t * 1.9)) : 0.0;
	float limit = 0.9 + wobble;
	if (r > limit) {
		discard;
	}
	float rn = r / max(limit, 0.01);
	float px = 1.0 / grid;
	vec3 col;
	float alpha;

	if (style_id < 0.5) {
		vec3 c = cells(m * 2.6 + vec2(0.0, t * 0.12), t * 0.5);
		float crack = 1.0 - smoothstep(0.03, 0.13, c.y);
		float heat = 0.5 + 0.5 * sin(t * 1.6 + c.z * 6.2831);
		vec3 crust = mix(vec3(0.07, 0.025, 0.022), primary_color.rgb * 0.42, step(0.72, c.z) * heat);
		crust = mix(crust, crust * 1.7, step(c.x, 0.2));
		col = mix(crust, mix(primary_color.rgb * 2.0, accent_color.rgb * 3.4, heat * 0.6 + 0.4), crack);
		// 池邊一圈燒紅的岸
		col = mix(col, primary_color.rgb * 1.7, step(1.0 - px * 3.0 / 0.9, rn) * 0.85);
		alpha = 0.96;
	} else if (style_id < 1.5) {
		vec3 c = cells(m * 3.2, 0.0);
		float grow = fract(t * (0.35 + c.z * 0.4) + c.z * 7.0);
		float size = 0.12 + 0.3 * grow;
		float alive = step(0.45, c.z) * step(grow, 0.86);
		float outline = step(abs(c.x - size), 0.045) * alive;
		float glint = step(length(vec2(c.x - size * 0.5)), 0.05) * alive * step(0.3, grow);
		float swirl = sin(m.x * 5.0 + sin(m.y * 4.0 + t * 0.7) * 1.6 + t * 0.5);
		vec3 base = mix(primary_color.rgb * 0.34, primary_color.rgb * 0.62, step(0.15, swirl));
		base = mix(base, primary_color.rgb * 0.2, step(swirl, -0.72));
		col = mix(base, accent_color.rgb * 1.9, clamp(outline + glint, 0.0, 1.0));
		col = mix(col, primary_color.rgb * 0.16, step(1.0 - px * 2.0 / 0.9, rn));
		alpha = 0.9;
	} else if (style_id < 2.5) {
		vec3 c = cells(m * 3.6, 0.0);
		float flicker = 0.5 + 0.5 * sin(t * (3.0 + c.z * 5.0) + c.z * 40.0);
		float crack = (1.0 - smoothstep(0.02, 0.1, c.y)) * step(0.25, flicker);
		vec3 char_col = mix(vec3(0.035, 0.028, 0.03), vec3(0.085, 0.05, 0.04), step(0.5, c.z));
		col = mix(char_col, mix(primary_color.rgb * 1.6, accent_color.rgb * 2.8, flicker), crack);
		// 焦痕往外用抖動散開，不是一刀切的圓。
		float edge = smoothstep(0.55, 1.0, rn);
		float dither = fract(dot(floor(local_xy * grid), vec2(0.5, 0.25)) + 0.125);
		if (edge > dither) {
			discard;
		}
		alpha = 0.9;
	} else {
		// 靠邊緣的微光交代範圍，脈衝由數股不規則流線帶過。
		float twist = a + rn * 1.7 - t * 1.35;
		float strand = sin(3.0 * twist + 0.65 * sin(5.0 * a + t * 1.5));
		float wake = sin(a * 8.0 - t * 3.0 + rn * 7.0);
		float edge = smoothstep(0.72, 0.99, rn);
		float crest = 0.92 + 0.026 * strand + 0.014 * wake;
		float outer = 1.0 - smoothstep(px * 0.5, px * 2.6, abs(rn - crest));
		float wave = fract(t * 0.95);
		float ripple = 1.0 - smoothstep(0.0, px * 3.5, abs(rn - wave - 0.04 * strand));
		float glint = smoothstep(-0.3, 1.05, strand + 0.36 * wake);
		float detail = outer * (0.22 + 0.78 * glint) + ripple * glint * (1.0 - wave);
		col = mix(primary_color.rgb * 1.3, accent_color.rgb * 2.65, min(detail, 1.0));
		alpha = detail + edge * 0.19 + glint * smoothstep(0.15, 0.85, rn) * 0.15;
	}

	ALBEDO = col;
	ALPHA = clamp(alpha * fade_alpha, 0.0, 0.96);
}
