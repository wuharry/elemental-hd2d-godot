// 連續的水柱與泥漿柱（BLUEPRINT 第 2 節法術例外）。頂點由 SoftFx 攤成面向鏡頭的帶子，表面當成圓柱來算光。
// UV = 沿線公尺數、橫向 -1..1；UV2.y = 亂數；NORMAL = 帶子的橫向；COLOR = 水色與強度，水色全暗代表泥漿。

#include "res://shaders/fx_light.gdshaderinc"
#include "res://shaders/fx_water.gdshaderinc"

varying vec4 hue;
varying vec3 side;
varying float lift;

void vertex() {
	hue = COLOR;
	side = (VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	// 出口平穩，越往前甩得越開。
	float sway = smoothstep(0.2, 3.0, UV.x);
	VERTEX += NORMAL * sin(UV.x * 2.6 - TIME * 17.0 + UV2.y * 40.0) * 0.06 * sway;
	VERTEX.y += sin(UV.x * 3.7 - TIME * 21.0 + UV2.y * 70.0) * 0.045 * sway;
	lift = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

// 順著水流拉長的起伏，往前捲得很快；兩層速度不同才像水在竄。
float ripples(vec2 p, float seed) {
	return 0.6 * noise(vec2(p.x * 2.3 - TIME * 24.0, p.y * 3.1 + seed)) + 0.4 * noise(vec2(p.x * 5.2 - TIME * 41.0, p.y * 6.3 - seed));
}

void fragment() {
	float seed = UV2.y * 50.0;
	float y = UV.y;
	float flow = ripples(UV, seed);
	// 邊緣被空氣撕得參差不齊，水量不足時從細處先斷。
	float ragged = (noise(vec2(UV.x * 3.1 - TIME * 19.0, seed + sign(y) * 7.0)) - 0.5) * 0.34;
	float edge = 1.0 - abs(y) + ragged - 0.17;
	// 竄出去的前端是圓的，不是一刀切平。
	float hold = smoothstep(0.0, 0.16, hue.a * 1.7 - 0.35 * noise(vec2(UV.x * 4.0 - TIME * 15.0, seed + 3.0)) - 0.75 * y * y);
	// 斜插進地面的那一段先碎開，不讓地面把水柱切成一條直邊。
	float landing = smoothstep(0.0, 0.08, lift - 0.03 - 0.26 * noise(vec2(UV.x * 5.0 - TIME * 22.0, y * 3.0 + seed)));
	float wet = smoothstep(0.0, 0.10, edge) * hold * landing;
	float e = 0.07;
	float along = ripples(UV + vec2(e, 0.0), seed) - flow;
	float cross_flow = ripples(UV + vec2(0.0, e), seed) - flow;
	vec2 across = normalize(side.xy + vec2(1e-5, 0.0));
	vec2 forward = vec2(across.y, -across.x);
	float round_y = clamp(y * 1.08, -0.97, 0.97);
	vec2 tilt = across * (round_y - cross_flow * 3.2) - forward * along * 2.4;
	tilt *= min(1.0, 0.97 / max(length(tilt), 0.001));
	float thick = 0.10 + sqrt(max(1.0 - round_y * round_y, 0.0)) * 0.66 * smoothstep(0.0, 0.35, edge);
	// 水色很暗的是泥漿：不透光，也沒有自己的光。
	float murk = 1.0 - smoothstep(0.35, 0.55, peak(hue.rgb));
	vec3 soot = mix(vec3(0.12, 0.38, 0.54), hue.rgb, murk);
	// 激流裡捲進空氣的白沫，成一縷一縷。
	thick *= 1.0 - 0.6 * smoothstep(0.60, 0.82, flow + 0.10 * abs(y)) * (1.0 - murk);
	vec3 tint;
	vec4 surface = water(tilt, thick, wet, murk, mix(0.62, 0.10, murk), hue.rgb, soot, SCREEN_UV, VIEWPORT_SIZE, tint);
	if (surface.a < 0.004) {
		discard;
	}
	NORMAL = normalize(vec3(tilt, sqrt(max(1.0 - dot(tilt, tilt), 0.0)) + 0.02));
	ALBEDO = tint;
	EMISSION = min(surface.rgb, vec3(MAX_HDR));
	ALPHA = surface.a;
	if (OUTPUT_IS_SRGB) {
		// 理由同 fx_soft：OpenGL 照不到太陽光。
		EMISSION += tint * mix(0.8, 4.0, murk);
		ALPHA = srgb_cover(surface.a);
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	vec3 got = min(LIGHT_COLOR * ATTENUATION / PI, vec3(2.6));
	float facing = dot(NORMAL, LIGHT);
	float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 90.0) * smoothstep(0.0, 0.2, facing);
	DIFFUSE_LIGHT += got * (0.30 + 0.70 * max(facing, 0.0));
	SPECULAR_LIGHT += min(got * shine * 2.4, vec3(1.6)) * ALPHA;
}
