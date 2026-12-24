shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// 電弧與能量束的光帶（BLUEPRINT 第 2 節法術例外）。頂點由 SoftFx 每幀攤成面向鏡頭的帶子。
// UV = 沿線公尺數、橫向 -1..1；UV2 = 樣式（0 電弧、1 光暈、2 能量流、4 風絲、5 光束；3 是水柱，另有材質）、亂數；COLOR = 色相與強度。

#include "res://shaders/fx_light.gdshaderinc"

varying vec4 hue;

void vertex() {
	hue = COLOR;
}

vec3 burn(float heat) {
	float h = clamp(heat, 0.0, 1.0);
	return pow(max(hue.rgb, vec3(0.002)), vec3(mix(2.1, 0.16, h))) * smoothstep(0.0, 0.9, h) * MAX_HDR;
}

// 光也要擋住背景。純加亮的雷在雪地、白牆前會整道消失；擋住後露出紫色的邊，暗處背景本來就近黑，看起來不變。
void fragment() {
	float y = abs(UV.y);
	float seed = UV2.y * 50.0;
	float power = hue.a;
	vec3 glow;
	float cover = 0.0;
	if (UV2.x < 0.5) {
		// 電弧：白熱的芯很細，外面一層元素色的電離光。沿線明暗不一，像真的電流通道。
		float pulse = 0.72 + 0.42 * noise(vec2(UV.x * 5.0 - TIME * 26.0, seed));
		float core = exp(-y * y * 46.0) * pulse;
		float sheath = max(exp(-y * 4.0) - 0.0183, 0.0) * 0.58;
		float g = core + sheath;
		// 強度低於 1 時從細處先斷，殘光因此碎成一段一段。
		float hold = smoothstep(0.0, 0.5, power * 1.5 - noise(vec2(UV.x * 7.0, seed + 4.0)) * (1.0 - min(power, 1.0)));
		// 電流減弱時整條往元素色退，不會剩一條死白的線。
		glow = burn(g * (0.22 + 0.86 * power)) * min(g, 1.0) * hold;
		cover = smoothstep(0.02, 0.26, g) * 0.92 * hold * min(power * 1.6, 1.0);
		// 擋住背景的那一圈自己也要亮，否則暗處的閃電像描了一圈黑邊。
		glow += hue.rgb * hue.rgb * cover * (1.0 - min(g, 1.0)) * 0.7;
	} else if (UV2.x < 1.5) {
		// 光暈：很寬很淡，把周圍空氣照亮。
		float g = max(exp(-y * y * 4.6) - 0.01, 0.0);
		g *= 0.7 + 0.5 * noise(vec2(UV.x * 1.7 - TIME * 9.0, seed));
		glow = burn(g * 0.5) * g * power;
		cover = min(peak(glow) * 2.2, 0.8);
	} else if (UV2.x > 4.5) {
		// 光束：筆直乾淨的白芯，外面一圈元素色的暈。不像電弧會斷成一段段：減弱時整條一起收細、退成元素色，最後剩一絲才熄。
		float shimmer = 0.92 + 0.08 * noise(vec2(UV.x * 2.6 - TIME * 38.0, seed));
		float pinch = clamp(power, 0.12, 1.0);
		float core = exp(-y * y * 58.0 / (pinch * pinch));
		float sheath = max(exp(-y * y * 4.4 / pinch) - 0.0123, 0.0) * 0.46;
		float g = (core + sheath) * shimmer;
		glow = burn(g * (0.16 + 0.92 * power)) * min(g, 1.0) * min(power * 2.4, 1.0);
		cover = smoothstep(0.02, 0.30, g) * 0.9 * min(power * 1.6, 1.0);
		glow += hue.rgb * hue.rgb * cover * (1.0 - min(g, 1.0)) * 0.6;
	} else if (UV2.x > 3.5) {
		// 風絲：沒有亮芯，幾縷細絲各走各的、忽有忽無，看得出流向但不成一條線。
		float drift = noise(vec2(UV.x * 0.9 - TIME * 5.0, seed)) - 0.5;
		float threads = noise(vec2(UV.x * 1.1 - TIME * 8.0, UV.y * 7.0 + drift * 6.0 + seed));
		float fine = noise(vec2(UV.x * 2.0 - TIME * 13.0, UV.y * 15.0 - drift * 9.0 - seed));
		float soft = (1.0 - y * y) * (1.0 - y * y);
		float g = soft * (0.16 + 0.72 * smoothstep(0.42, 0.95, threads) + 0.34 * smoothstep(0.50, 0.95, fine));
		glow = burn(g * 0.72 * power) * min(g * 1.2, 1.0);
		cover = smoothstep(0.10, 0.70, g) * 0.82 * min(power, 1.0);
		glow += hue.rgb * hue.rgb * cover * 0.30;
	} else {
		// 能量流：慢的大渦把邊緣推得參差，快的細絲順著行進方向拉長，兩層都往命中端捲。
		float swirl = noise(vec2(UV.x * 1.5 - TIME * 14.0, UV.y * 1.3 + seed)) - 0.5;
		float strands = noise(vec2(UV.x * 2.3 - TIME * 27.0, UV.y * 6.0 + swirl * 5.0 - seed));
		float edge = y + swirl * 0.75;
		float body = smoothstep(0.95, 0.05, edge) * (0.2 + 1.1 * strands * strands);
		float core = exp(-edge * edge * 14.0) * (0.42 + 0.75 * strands);
		float g = (body * 0.62 + core * 0.75) * smoothstep(1.0, 0.6, y);
		glow = burn(g * power) * min(g, 1.0);
		cover = max(min(g, 1.0) * 0.6 * min(power, 1.0), min(peak(glow) * 0.8, 0.9));
	}
	ALBEDO = glow;
	ALPHA = clamp(cover, 0.0, 1.0);
	if (OUTPUT_IS_SRGB) {
		ALPHA = srgb_cover(ALPHA);
	}
}
