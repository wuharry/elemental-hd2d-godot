shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
// 地面法術場。像素格固定 32 px／公尺（world_radius 由程式傳入），不隨場的大小縮放。
// style_id：0 熔岩（暗色岩殼＋流動的亮裂縫）、1 毒池（濁液＋冒起又破掉的泡）、
//           2 火場、3 通用脈衝、4 超導、5 磁吸、6 磁斥。

instance uniform vec4 primary_color : source_color = vec4(0.95, 0.45, 0.15, 1.0);
instance uniform vec4 accent_color : source_color = vec4(1.0, 0.85, 0.25, 1.0);
instance uniform float effect_time = 0.0;
// Negative age keeps environmental lava vents on their original, persistent surface.
instance uniform float field_age = -1.0;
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

	bool field = field_age >= 0.0 && (style_id < 1.5 || (style_id > 3.5 && style_id < 4.5));
	float wobble = 0.06 * sin(a * 5.0 + t * 1.3) + 0.035 * cos(a * 9.0 - t * 1.9);
	float limit = style_id < 2.5 ? 0.9 + wobble : 0.9;
	float front = smoothstep(0.0, 0.24, field_age);
	if (field) {
		limit = (0.93 + wobble * 0.56) * mix(0.19, 1.0, front);
	} else if (style_id > 4.5) {
		limit = 1.0 / 1.05;
	}
	if (r > limit) {
		discard;
	}
	float rn = r / max(limit, 0.01);
	float px = 1.0 / grid;
	vec3 col;
	float alpha;

	if (style_id < 0.5 && !field) {
		vec3 c = cells(m * 2.6 + vec2(0.0, t * 0.12), t * 0.5);
		float crack = 1.0 - smoothstep(0.03, 0.13, c.y);
		float heat = 0.5 + 0.5 * sin(t * 1.6 + c.z * 6.2831);
		vec3 crust = mix(vec3(0.07, 0.025, 0.022), primary_color.rgb * 0.42, step(0.72, c.z) * heat);
		crust = mix(crust, crust * 1.7, step(c.x, 0.2));
		col = mix(crust, mix(primary_color.rgb * 2.0, accent_color.rgb * 3.4, heat * 0.6 + 0.4), crack);
		// 池邊一圈燒紅的岸
		col = mix(col, primary_color.rgb * 1.7, step(1.0 - px * 3.0 / 0.9, rn) * 0.85);
		alpha = 0.96;
	} else if (style_id < 0.5) {
		// A moving current underneath larger, slowly shearing islands of basalt.
		vec2 shear = sin(m.yx * 4.0 + t * 0.72 + sin(m * 6.0));
		vec3 c = cells((m + shear * 0.056 + sin(m.yx * 15.0 + shear) * 0.023) * 2.23, t * 0.23);
		float flow = 0.5 + 0.5 * sin(8.0 * m.y + 3.0 * shear.x - t * 2.6 + c.z);
		float seam = c.y - flow * 0.083 - smoothstep(0.82, 1.0, rn) * 0.14;
		float heat = 1.0 - smoothstep(0.01, 0.135, seam);
		vec3 crust = mix(vec3(0.045, 0.017, 0.037), vec3(0.19, 0.044, 0.029), step(0.39, c.z));
		crust += vec3(0.45, 0.04, 0.006) * (1.0 - smoothstep(0.04, 0.25, seam));
		vec3 melt = mix(vec3(1.67, 0.083, 0.014), vec3(2.84, 1.28, 0.14), flow * heat);
		col = mix(crust, melt, heat);
		alpha = 0.96;
	} else if (style_id < 1.5) {
		vec2 eddy = sin(4.6 * m.yx + sin(m * 3.4 + t) + vec2(0.9, -1.13) * t);
		float swirl = sin(8.0 * r - t * 1.28 + eddy.x * 2.4 + eddy.y * 1.8 + 0.31 * sin(17.0 * m.x + eddy.y * 2.0));
		vec3 c = cells((m + 0.06 * eddy) * 2.4, t * 0.25);
		float grow = fract(t * (0.5 + c.z * 0.4) + c.z * 7.0);
		float foam = (1.0 - smoothstep(0.018, 0.076, abs(c.x - 0.27 * grow))) * step(0.52, c.z) * (1.0 - grow);
		float scum = smoothstep(0.68, 0.99, swirl) * 0.46 + smoothstep(0.89, 1.0, rn) * 0.56;
		vec3 liquid = mix(vec3(0.012, 0.064, 0.075), vec3(0.06, 0.29, 0.07), step(-0.18, swirl));
		col = mix(liquid, vec3(0.76, 1.46, 0.09), clamp(scum + foam * 1.4, 0.0, 1.0));
		alpha = 0.92;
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
	} else if (style_id > 4.5) {
		// Two poles. A wide moving crest makes the force readable even mid-cast.
		float travel = style_id > 5.5 ? field_age : 1.0 - field_age;
		float bend = sin(2.0 * a) * sin(rn * 3.14159);
		float line = sin(10.0 * a + 4.3 * bend);
		float strand = smoothstep(0.69, 1.0, line);
		float wave = abs(rn - travel - 0.075 * bend);
		float crest = 1.0 - smoothstep(0.01, 0.18, wave);
		float rim = (1.0 - smoothstep(px, 3.5 * px, 1.0 - rn)) * smoothstep(-0.32, 1.0, line);
		vec3 pole = mix(vec3(0.06, 0.53, 2.0), vec3(2.1, 0.065, 0.42), smoothstep(-0.15, 0.15, q.x));
		col = pole * (1.0 + 0.55 * crest) + vec3(0.57) * strand * crest;
		alpha = (strand * (0.28 + 0.77 * crest) + 0.38 * crest + rim) * smoothstep(0.04, 0.24, rn);
	} else if (style_id > 3.5) {
		// Electric impulse crosses static, fractured ice sheets.
		vec2 vein = 0.052 * sin(m.yx * 18.0 + sin(m * 9.0) * 2.0);
		vec3 ice = cells(m * vec2(2.23, 3.07) + vec2(m.y * 0.68, 0.0) + vein, 0.0);
		float pulse = fract(t * 1.44 - rn * 0.57 - ice.z * 0.12);
		float charge = 1.0 - smoothstep(0.0, 0.36, pulse);
		float crack = 1.0 - smoothstep(0.016, 0.091 + charge * 0.19, ice.y);
		float facet = floor(ice.z * 4.0) * 0.25;
		vec3 sheet = mix(vec3(0.028, 0.058, 0.22), vec3(0.058, 0.43, 0.78), facet);
		sheet += vec3(0.06, 0.21, 0.32) * step(0.82, sin(27.0 * (m.x + 0.64 * m.y) + ice.z * 8.0)) * facet;
		float rim = smoothstep(0.88, 1.0, rn) * step(0.38, ice.z);
		col = mix(sheet, mix(vec3(0.28, 0.47, 1.32), vec3(1.46, 2.58, 2.94), charge), max(crack, rim));
		alpha = 0.67 + 0.31 * max(crack, rim);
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

	if (field) {
		col += accent_color.rgb * (1.0 - front) * smoothstep(0.63, 0.98, rn) * 1.9;
	}
	ALBEDO = col;
	ALPHA = clamp(alpha * fade_alpha, 0.0, 0.96);
}
