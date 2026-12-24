// 法術的冰：冰錐、命中時長出的冰晶與碎冰（BLUEPRINT 第 2 節法術例外）。網格由 SoftMesh 產生。
// COLOR = 離三條稜線的距離（重心座標）；INSTANCE_CUSTOM = 亂數、壽命進度、殘留的法術光。單獨的網格沒有實例資料，全為 0。

#include "res://shaders/fx_light.gdshaderinc"

#ifdef SOFT_REFRACT
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
#endif

varying vec3 ridge_at;
varying vec3 inside;
varying flat vec4 data;
varying float glint;

void vertex() {
	ridge_at = COLOR.rgb;
	data = INSTANCE_CUSTOM;
	inside = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	float seed = data.x * 31.0;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.0);
	float edge = min(ridge_at.x, min(ridge_at.y, ridge_at.z));
	float ridge = 1.0 - smoothstep(0.0, 0.10, edge);
	// 冰裡面的裂面：沿著視線往內推一點再取雜訊，轉動時會跟著閃。
	vec3 deep = inside * 9.0 + NORMAL * 1.3 + seed;
	float flaw = 1.0 - abs(noise(deep.xy + deep.z * 0.7) * 2.0 - 1.0);
	flaw = pow(flaw, 5.0);
	float cloudy = noise(deep.yz * 0.55 + deep.x * 0.4);
	vec3 clear = vec3(0.50, 0.83, 1.0);
	float milk = clamp(ridge * 0.75 + flaw * 0.55 + rim * 0.35 + cloudy * 0.22, 0.0, 1.0);
	vec3 through = clear * 0.10;
	float glare = 0.0;
#ifdef SOFT_REFRACT
	vec2 bend = NORMAL.xy * 34.0 * vec2(-1.0, 1.0) / VIEWPORT_SIZE * min(VIEWPORT_SIZE.y / 720.0, 2.0);
	vec3 back = textureLod(screen_tex, clamp(SCREEN_UV + bend, vec2(0.001), vec2(0.999)), 0.0).rgb;
	// 大白天的雪地亮到爆表，照實透過來冰就跟著全白，敵人射來的冰錐會看不見；背景越亮，冰越深。
	glare = smoothstep(0.55, 1.3, peak(back));
	through = back * clear * clear * 0.80;
	through *= min(1.0, mix(1.0, 0.36, glare) / max(peak(through), 0.001));
#endif
	// 朝上的面映著天光，同一塊冰才分得出每一面。
	float sky = smoothstep(-0.1, 1.0, NORMAL.y);
	ALBEDO = mix(vec3(0.05, 0.18, 0.32), vec3(0.50, 0.66, 0.78), milk);
	EMISSION = through * (1.0 - milk * 0.75) + clear * clear * (0.03 + 0.12 * sky + 0.10 * rim + 0.20 * ridge + 0.12 * flaw)
		+ clear * clear * data.z * (0.08 + 0.42 * ridge + 0.22 * rim);
	ALBEDO = mix(ALBEDO, vec3(0.03, 0.17, 0.36) + 0.30 * ridge, glare * 0.8);
	EMISSION = min(EMISSION * mix(1.0, 0.45, glare), vec3(MAX_HDR));
	// 小冰晶整面一起閃；結冰的水窪面積大，要拆成一片片，不然大太陽下是一塊白板。
	glint = mix(0.10, 0.6, smoothstep(0.40, 0.78, noise(inside.xz * 4.0 + seed)));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
#ifdef SOFT_REFRACT
	// 寫了 ALPHA 才會排進讀得到畫面的那一輪。
	ALPHA = 1.0;
#endif
}

void light() {
	// 自己的閃光就貼在旁邊、白天又有大太陽，不壓低會把每一面都照成白的。
	vec3 got = LIGHT_COLOR * ATTENUATION / PI;
	got *= min(1.0, 0.72 / max(peak(got), 0.001));
	float facing = dot(NORMAL, LIGHT);
	// 每一面都是平的，亮點因此整面一起閃，像真的冰晶。
	float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 26.0) * smoothstep(-0.05, 0.2, facing);
	// 背光面透出一點光。
	DIFFUSE_LIGHT += got * (0.16 + 0.84 * max(facing, 0.0) + 0.22 * max(-facing, 0.0));
	SPECULAR_LIGHT += min(got * shine * glint * 2.4, vec3(1.5));
}
