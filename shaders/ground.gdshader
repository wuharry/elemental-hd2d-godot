shader_type spatial;
#include "res://shaders/route_cut.gdshaderinc"
// 地面：底層／土層／路面三層，依路徑遮罩混合；側面（懸崖、河岸、裂谷壁）用另一張貼圖。
// 遮罩先對齊到像素格再判斷，所以邊界是一格一格的鋸齒，不是平滑漸層。
// 各場景只換貼圖與色調，混合方式全場景相同。

uniform sampler2D base_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D base_n : hint_normal, filter_nearest_mipmap, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_nearest_mipmap, repeat_enable;
uniform sampler2D path_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D path_n : hint_normal, filter_nearest_mipmap, repeat_enable;
uniform sampler2D side_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D side_n : hint_normal, filter_nearest_mipmap, repeat_enable;
uniform sampler2D mask_tex : filter_linear, repeat_disable; // R=路面 G=土（下半段）與踩踏（上半段） B=鄰區土 A=路口編號
instance uniform vec2 slab_center = vec2(0.0);
uniform sampler2DArray route_colors : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2DArray route_normals : hint_normal, filter_nearest_mipmap, repeat_enable;
uniform vec4 route_gates[4];    // xy = 本側門心，zw = 外向法線
uniform vec4 route_targets[4];  // xy = 彼側門心，zw = 外向法線
uniform vec4 route_settings[4]; // 共同路半寬、方位符號、對面地面及路面粗糙度
uniform vec4 route_layers[12];  // 每個入口依序三層，rgb = 線性色調，a = 貼圖編號
uniform vec3 route_extent;
uniform vec3 base_tint : source_color = vec3(1.0);
uniform vec3 dirt_tint : source_color = vec3(1.0);
uniform vec3 path_tint : source_color = vec3(1.0);
uniform vec3 side_tint : source_color = vec3(1.0);
uniform float world_size = 96.0;
uniform float texel_scale = 0.5;
uniform float path_roughness = 0.78;
uniform float base_roughness = 1.0;
// 路面踩踏：中央踩得較亮，路緣較暗並缺角。0 = 整條同色。
uniform float wear_amount = 1.0;
global uniform float rain_wetness;
global uniform float rain_intensity;
global uniform float water_reflection_y;

varying vec3 wpos;
varying vec3 wnrm;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// x = 路面深淺斑塊，y = 路緣缺角。
vec2 wear_noise(vec2 cell) {
	return vec2((vnoise(cell / 58.0) - 0.5) * 0.55 + (hash(floor(cell / 2.0)) - 0.5) * 0.2,
		vnoise(cell / 13.0 + 7.0) * 0.6 + vnoise(cell / 4.0 + 19.0) * 0.3 + hash(cell + 31.0) * 0.1);
}

void vertex() {
	// 地表水平方向以區域局部座標取樣，旋轉的鄰區和原場景看到相同的路與濕地。
	wpos = vec3(VERTEX.x + slab_center.x, (MODEL_MATRIX * vec4(VERTEX, 1.0)).y, VERTEX.z + slab_center.y);
	wnrm = NORMAL;
}

void fragment() {
	if (route_cut((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz)) {
		discard;
	}
	if (INV_VIEW_MATRIX[3].y < water_reflection_y && wpos.y < water_reflection_y - 0.02) {
		discard;
	}
	if (wnrm.y < 0.7) {
		// 側面：依朝向選投影軸；越往下越暗，裂谷才看起來深
		vec2 suv = (abs(wnrm.x) > abs(wnrm.z) ? vec2(wpos.z, -wpos.y) : vec2(wpos.x, -wpos.y)) * texel_scale;
		float depth = clamp(-wpos.y / 7.0, 0.0, 1.0);
		ALBEDO = texture(side_tex, suv).rgb * side_tint * mix(1.0, 0.18, depth);
		NORMAL_MAP = texture(side_n, suv).rgb;
		NORMAL_MAP_DEPTH = 1.4;
		ROUGHNESS = 0.95;
	} else {
		vec2 uv = wpos.xz * texel_scale;
		vec2 cell = floor(wpos.xz * 32.0);
		vec2 muv = (cell + 0.5) / 32.0 / world_size + 0.5;
		vec4 m = texture(mask_tex, muv);
		float wear = max(m.g * 2.0 - 1.0, 0.0);
		m.g = min(m.g * 2.0, 1.0);
		float blend = 0.0;
		float align_road = 0.0;
		vec2 other_pos = wpos.xz;
		mat2 rotation = mat2(1.0);
		int edge = -1;
		vec4 profile = vec4(0.0);
		vec2 common = cell;
		float crossing = 0.0;
		if (m.a > 0.0) {
			// 編號採最近一格，避免過濾把第三個出口邊緣插值成第一或第二個出口。
			ivec2 dims = textureSize(mask_tex, 0);
			ivec2 px = clamp(ivec2(muv * vec2(dims)), ivec2(0), dims - 1);
			int marker = int(round(texelFetch(mask_tex, px, 0).a * 255.0));
			edge = marker > 0 ? marker >> 6 : -1;
			crossing = float((marker & 63) - 1) / 62.0;
		}
		if (edge >= 0) {
			vec4 gate = route_gates[edge];
			vec4 target = route_targets[edge];
			profile = route_settings[edge];
			// 將本側外向轉到對側內向，包含直角彎和兩端同向的洞口。
			vec2 axis = vec2(-dot(gate.zw, target.zw), gate.w * target.z - gate.z * target.w);
			rotation = mat2(axis, vec2(-axis.y, axis.x));
			vec2 offset = wpos.xz - gate.xy;
			other_pos = target.xy + rotation * offset;
			float inward = abs(dot(offset, gate.zw));
			float side = abs(dot(offset, vec2(-gate.w, gate.z)));
			float width = (1.0 - smoothstep(route_extent.y, route_extent.z, side)) * crossing;
			float reach = (1.0 - smoothstep(0.0, route_extent.x, inward)) * width;
			common = profile.y > 0.0 ? cell : floor(other_pos * 32.0);
			// 只在門口收束路寬，遠處仍依原路彎曲。兩面使用反向的同一張斑塊。
			align_road = (1.0 - smoothstep(0.35, 3.6, inward)) * width;
			float road = 1.0 - smoothstep(profile.x - 0.5, profile.x + 0.5, side);
			m.r = mix(m.r, road, align_road);
			wear = mix(wear, clamp(1.0 - side / profile.x, 0.0, 1.0), align_road);
			float patch = vnoise(common / 26.0) * 0.64 + vnoise(common / 8.0) * 0.24 + hash(common) * 0.12;
			float grain = 0.5 + profile.y * (patch - 0.5) * 1.35;
			blend = mix(reach * 0.5, smoothstep(0.08, 0.92, reach * grain), 0.82);
		}
		float n = hash(common) * 0.14 + hash(floor(common / 4.0)) * 0.22 - 0.18;
		vec2 rub = wear_noise(common);
		if (align_road < 1.0 && edge >= 0 && profile.y < 0.0) {
			n = mix(hash(cell) * 0.14 + hash(floor(cell / 4.0)) * 0.22 - 0.18, n, align_road);
			rub = mix(wear_noise(cell), rub, align_road);
		}
		float path = step(0.5, m.r + n);
		float dirt = step(0.5, m.g + n);
		// 路緣成片缺角，露出那裡原本的土、雪、苔或草，最多伸進路寬約兩成。
		path -= step(wear * 2.4 + mix(1.0, 0.36, wear_amount), rub.y) * path;
		// 分成四階、對齊像素格，不做平滑漸層。
		float tread = floor(clamp(wear + rub.x, 0.0, 0.999) * 4.0) / 3.0;
		float tone = mix(1.0, mix(0.74, 1.12, tread), wear_amount);

		vec3 b = texture(base_tex, uv).rgb * base_tint;
		// 大片的深淺變化，避免整片同色
		float patch = hash(floor(cell / 48.0)) * 0.5 + hash(floor((cell + 17.0) / 96.0)) * 0.5;
		b *= mix(0.88, 1.06, patch);

		vec3 col = mix(b, texture(dirt_tex, uv).rgb * dirt_tint, dirt);
		col = mix(col, texture(path_tex, uv).rgb * path_tint * tone, path);

		vec3 nm = texture(base_n, uv).rgb;
		nm = mix(nm, texture(dirt_n, uv).rgb, dirt);
		nm = mix(nm, texture(path_n, uv).rgb, path);

		float rough = mix(base_roughness, path_roughness, path);
		float spec = mix(0.2, 0.5, path);
		if (blend > 0.0) {
			float soil = step(0.5, m.b + n);
			int layer = path > 0.5 ? 2 : (soil > 0.5 ? 1 : 0);
			vec4 tile = route_layers[3 * edge + layer];
			vec3 coord = vec3(other_pos * texel_scale, tile.w);
			vec3 incoming = texture(route_colors, coord).rgb * tile.rgb;
			vec3 detail = texture(route_normals, coord).rgb;
			if (layer == 0) {
				vec2 c = floor(other_pos * 32.0);
				float variation = hash(floor(c / 48.0)) * 0.5 + hash(floor((c + 17.0) / 96.0)) * 0.5;
				incoming *= mix(0.88, 1.06, variation);
			} else if (layer == 2) {
				incoming *= tone; // 兩側用同一份踩痕，過門才沒有接縫
			}
			detail.xy = transpose(rotation) * (detail.xy - vec2(0.5)) + vec2(0.5);
			nm = mix(nm, detail, blend);
			col = mix(col, incoming, blend);
			rough = mix(rough, mix(profile.z, profile.w, path), blend);
			dirt = mix(dirt, soil, blend);
		}
		if (rain_wetness > 0.001) {
			// 水窪與雨滴波紋都對齊 32 px/m 世界像素格，保留鋸齒硬邊而非柔和漸層。
			vec2 p_pos = (cell + 0.5) / 32.0;
			float p_noise = vnoise(p_pos * 0.28) * 0.68 + vnoise(p_pos * 0.78 + vec2(7.3, 4.1)) * 0.32;
			if (align_road > 0.0 && profile.y < 0.0) {
				vec2 shared_pos = (common + 0.5) / 32.0;
				float shared_noise = vnoise(shared_pos * 0.28) * 0.68 + vnoise(shared_pos * 0.78 + vec2(7.3, 4.1)) * 0.32;
				p_noise = mix(p_noise, shared_noise, align_road);
			}
			float surface_hold = max(path, dirt * 0.8);
			float puddle_bias = mix(-0.18, 0.22, surface_hold);
			float puddle = step(0.54 - rain_wetness * 0.16 - puddle_bias, p_noise) * smoothstep(0.05, 0.35, rain_wetness);

			float damp = rain_wetness * mix(0.62, 1.0, surface_hold);
			col *= mix(1.0, mix(0.76, 0.52, surface_hold), damp);
			col = mix(col, col * 0.58 + vec3(0.01, 0.018, 0.03), puddle * 0.88);

			vec3 puddle_n = vec3(0.5, 0.5, 1.0);
			float ripple_glint = 0.0;
			if (puddle > 0.5 && rain_intensity > 0.01) {
				vec2 r_grid = floor(p_pos * 1.15);
				vec2 r_local = fract(p_pos * 1.15) - 0.5;
				float seed = hash(r_grid);
				float t_drop = TIME * (1.1 + seed * 0.55) + seed * 19.0;
				float cycle = fract(t_drop);
				float active = step(0.55, hash(r_grid + floor(t_drop) * 13.7));
				float fade = clamp(1.0 - cycle / 0.55, 0.0, 1.0) * active;
				vec2 drop_off = (vec2(hash(r_grid + vec2(3.1, 1.7)), hash(r_grid + vec2(9.7, 5.3))) - 0.5) * 0.42;
				float dist = length(r_local - drop_off);
				float radius = (cycle / 0.55) * 0.32;
				float ring = exp(-pow((dist - radius) * 32.0, 2.0)) * fade;
				vec2 r_dir = normalize(r_local - drop_off + vec2(0.0001));
				puddle_n.xy += r_dir * ring * 0.24 * rain_intensity;
				ripple_glint = ring * rain_intensity;
			}
			nm = mix(nm, normalize(puddle_n * 2.0 - 1.0) * 0.5 + 0.5, puddle);
			float wet_rough = mix(rough, mix(0.46, 0.16, surface_hold), rain_wetness);
			rough = mix(wet_rough, 0.025, puddle);
			float wet_spec = mix(spec, mix(0.58, 0.88, surface_hold), rain_wetness);
			spec = mix(wet_spec, 1.0, puddle);
			col += vec3(0.05, 0.07, 0.1) * ripple_glint;
		}
		ALBEDO = col;
		NORMAL_MAP = nm;
		NORMAL_MAP_DEPTH = 1.4;
		ROUGHNESS = rough;
		SPECULAR = spec;
	}
}
