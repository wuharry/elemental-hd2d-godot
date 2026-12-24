extends SceneTree
## godot --path . --resolution 320x200 --script res://tools/gen_soft_fx.gd
## 法術的柔邊序列幀（BLUEPRINT 第 2 節法術例外）。用 GPU 算 3D 流體再投影成圖，所以要真實顯示卡，不能加 --headless。
## 產出 res://assets/fx/ 兩張同排列的 2048×2048 圖集，每格 256×256，每種兩列共 16 格，約半分鐘：
##   soft_light.png  R 右光、G 左光、B 頂光、A 底光（已乘上覆蓋率）
##   soft_body.png   R 前光、G 背光、B 熱度、A 覆蓋率
## 光只記「從這個方向照來時多亮」，顏色與實際光源由 fx_soft.gdshader 在遊戲裡套上（A4：貼圖不畫光影）。
## 預覽圖輸出 test_output/soft_fx_preview.png，不入 Git。

const OUT_LIGHT := "res://assets/fx/soft_light.png"
const OUT_BODY := "res://assets/fx/soft_body.png"
const PREVIEW := "res://test_output/soft_fx_preview.png"
const N := 192
const CELL := 256
const COLUMNS := 8
const FRAMES := 16
const JACOBI := 64

## frames：這種序列佔用的時間範圍（秒，模擬時間）。其餘是流體參數。
const SEQUENCES := [
	# 火舌：一股短促的噴流，前端竄出、尾端脫離後撕碎。圖的上方是行進方向，遊戲裡沿速度擺放。
	{"name": "flame", "dt": 0.005, "from": 0.11, "to": 0.50, "buoyancy": 9.0, "weight": 0.1, "cool": 2.7, "burn": 7.5,
		"soot": 0.12, "expand": 1.0, "confine": 0.40, "turb": 34.0, "turb_freq": 4.6, "fade": 4.0, "drag": 0.9,
		"sigma": 7.0, "glow": 5.6, "loop": 0.0},
	# 煙：密度高、溫度低，慢慢翻滾散開。
	{"name": "smoke", "dt": 0.010, "from": 0.05, "to": 1.10, "buoyancy": 2.6, "weight": 0.1, "cool": 0.7, "burn": 0.0,
		"soot": 0.0, "expand": 0.0, "confine": 0.72, "turb": 15.0, "turb_freq": 4.4, "fade": 1.25, "drag": 2.3,
		"sigma": 8.5, "glow": 0.0, "loop": 0.0},
	# 爆炸：燃料在極短時間燒完並膨脹，表面起菜花狀的翻滾，隨後轉成裂縫透光的濃煙。
	{"name": "blast", "dt": 0.007, "from": 0.014, "to": 0.80, "buoyancy": 2.8, "weight": 0.1, "cool": 2.5, "burn": 12.0,
		"soot": 0.80, "expand": 2.9, "confine": 0.66, "turb": 24.0, "turb_freq": 5.4, "fade": 1.3, "drag": 2.4,
		"sigma": 11.0, "glow": 5.0, "loop": 0.0},
	# 立火：底部持續供燃，擷取穩定後的一段並首尾交疊成循環。
	{"name": "tongue", "dt": 0.009, "from": 0.95, "to": 1.65, "buoyancy": 13.0, "weight": 0.1, "cool": 2.7, "burn": 5.0,
		"soot": 0.02, "expand": 1.5, "confine": 0.5, "turb": 20.0, "turb_freq": 4.4, "fade": 5.0, "drag": 1.2,
		"sigma": 5.0, "glow": 5.2, "loop": 1.0},
]

const HEAD := """
layout(push_constant, std430) uniform Params {
	vec4 a; // dt, time, sequence, seed
	vec4 b; // buoyancy, weight, cool, burn
	vec4 c; // soot, expand, confine, turb
	vec4 d; // turb_freq, fade, drag, mode
	vec4 e; // sigma, glow, frame x, frame y
	vec4 f; // blend weight, unused
} p;
float hash(vec3 q) {
	q = fract(q * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec3 q) {
	vec3 i = floor(q);
	vec3 w = fract(q);
	w = w * w * w * (w * (w * 6.0 - 15.0) + 10.0);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), w.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), w.x), w.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), w.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), w.x), w.y), w.z);
}
float fbm(vec3 q) {
	float s = 0.0;
	float g = 0.5;
	for (int i = 0; i < 4; i++) {
		s += g * (noise(q) * 2.0 - 1.0);
		q = q * 2.03 + 17.1;
		g *= 0.5;
	}
	return s;
}
vec3 potential(vec3 q) {
	return vec3(fbm(q), fbm(q + 41.7), fbm(q - 23.9));
}
vec3 swirl(vec3 q) {
	const float h = 0.06;
	vec3 x = potential(q + vec3(h,0,0)) - potential(q - vec3(h,0,0));
	vec3 y = potential(q + vec3(0,h,0)) - potential(q - vec3(0,h,0));
	vec3 z = potential(q + vec3(0,0,h)) - potential(q - vec3(0,0,h));
	return vec3(y.z - z.y, z.x - x.z, x.y - y.x) / (2.0 * h);
}
"""

const GRID := """
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
"""

## 起始狀態。scal = (溫度, 煙塵, 燃料, 0)，座標範圍 -1..1。
const INIT := """
layout(set = 0, binding = 0, rgba16f) uniform writeonly image3D dst_vel;
layout(set = 0, binding = 1, rgba16f) uniform writeonly image3D dst_scal;
float blob(vec3 q, vec3 at, float r) {
	return 1.0 - length(q - at) / r;
}
void main() {
	ivec3 id = ivec3(gl_GlobalInvocationID);
	vec3 q = (vec3(id) + 0.5) / N * 2.0 - 1.0;
	int kind = int(p.a.z + 0.5);
	vec3 v = vec3(0.0);
	vec4 s = vec4(0.0);
	float n = fbm(q * 5.0 + p.a.w);
	if (kind == 1) {
		float d = -1.0;
		for (int i = 0; i < 9; i++) {
			vec3 h = vec3(hash(vec3(i, 2.3, p.a.w)), hash(vec3(i, 5.9, p.a.w)), hash(vec3(i, 9.4, p.a.w))) * 2.0 - 1.0;
			d = max(d, blob(q, vec3(0.0, -0.10, 0.0) + h * 0.25, 0.19 + 0.08 * h.x));
		}
		float m = smoothstep(0.0, 0.34, d + n * 0.7);
		s = vec4(m * 0.6, m, 0.0, 0.0);
		v = q * 3.2 * m * (0.4 + noise(normalize(q + 1e-4) * 3.0 + p.a.w)) + swirl(q * 2.6 + p.a.w) * 0.36 * m;
	} else if (kind == 2) {
		float d = -1.0;
		for (int i = 0; i < 10; i++) {
			vec3 h = vec3(hash(vec3(i, 3.3, p.a.w)), hash(vec3(i, 8.9, p.a.w)), hash(vec3(i, 6.4, p.a.w))) * 2.0 - 1.0;
			d = max(d, blob(q, vec3(0.0, -0.06, 0.0) + h * 0.21, 0.15 + 0.07 * h.z));
		}
		float m = smoothstep(0.0, 0.32, d + n * 0.6);
		s = vec4(m, m * 0.15, m, 0.0);
		v = q * 5.0 * m * (0.5 + noise(normalize(q + 1e-4) * 3.2 + p.a.w)) + swirl(q * 3.0 + p.a.w) * 0.4 * m;
	}
	imageStore(dst_vel, id, vec4(v, 0.0));
	imageStore(dst_scal, id, s);
}
"""

const ADVECT := """
layout(set = 0, binding = 0) uniform sampler3D vel;
layout(set = 0, binding = 1) uniform sampler3D src;
layout(set = 0, binding = 2, rgba16f) uniform writeonly image3D dst;
void main() {
	ivec3 id = ivec3(gl_GlobalInvocationID);
	vec3 uvw = (vec3(id) + 0.5) / N;
	vec3 back = uvw - texture(vel, uvw).xyz * p.a.x * 0.5 * p.d.w;
	imageStore(dst, id, texture(src, back));
}
"""

## MacCormack 修正：保住捲曲的細節，不被數值擴散抹平。
const CORRECT := """
layout(set = 0, binding = 0) uniform sampler3D vel;
layout(set = 0, binding = 1) uniform sampler3D src;
layout(set = 0, binding = 2) uniform sampler3D ahead;
layout(set = 0, binding = 3) uniform sampler3D behind;
layout(set = 0, binding = 4, rgba16f) uniform writeonly image3D dst;
void main() {
	ivec3 id = ivec3(gl_GlobalInvocationID);
	vec3 uvw = (vec3(id) + 0.5) / N;
	vec3 back = (uvw - texture(vel, uvw).xyz * p.a.x * 0.5) * N - 0.5;
	ivec3 base = ivec3(floor(back));
	vec4 low = vec4(1e9);
	vec4 high = vec4(-1e9);
	for (int i = 0; i < 8; i++) {
		vec4 s = texelFetch(src, clamp(base + ivec3(i & 1, (i >> 1) & 1, i >> 2), ivec3(0), ivec3(N - 1.0)), 0);
		low = min(low, s);
		high = max(high, s);
	}
	vec4 r = texelFetch(ahead, id, 0) + 0.5 * (texelFetch(src, id, 0) - texelFetch(behind, id, 0));
	imageStore(dst, id, clamp(r, low, high));
}
"""

const CURL := """
layout(set = 0, binding = 0) uniform sampler3D vel;
layout(set = 0, binding = 1, rgba16f) uniform writeonly image3D dst;
vec3 at(ivec3 q) { return texelFetch(vel, clamp(q, ivec3(0), ivec3(N - 1.0)), 0).xyz; }
void main() {
	ivec3 id = ivec3(gl_GlobalInvocationID);
	vec3 x = at(id + ivec3(1,0,0)) - at(id - ivec3(1,0,0));
	vec3 y = at(id + ivec3(0,1,0)) - at(id - ivec3(0,1,0));
	vec3 z = at(id + ivec3(0,0,1)) - at(id - ivec3(0,0,1));
	vec3 w = vec3(y.z - z.y, z.x - x.z, x.y - y.x) * N * 0.25;
	imageStore(dst, id, vec4(w, length(w)));
}
"""

## 燃燒、冷卻、浮力、渦度補償與紊流。燃燒速率寫進 vel.w，下一步當成膨脹源。
const REACT := """
layout(set = 0, binding = 0) uniform sampler3D vel;
layout(set = 0, binding = 1) uniform sampler3D scal;
layout(set = 0, binding = 2) uniform sampler3D curl;
layout(set = 0, binding = 3, rgba16f) uniform writeonly image3D dst_vel;
layout(set = 0, binding = 4, rgba16f) uniform writeonly image3D dst_scal;
float w(ivec3 q) { return texelFetch(curl, clamp(q, ivec3(0), ivec3(N - 1.0)), 0).w; }
void main() {
	ivec3 id = ivec3(gl_GlobalInvocationID);
	vec3 q = (vec3(id) + 0.5) / N * 2.0 - 1.0;
	vec3 v = texelFetch(vel, id, 0).xyz;
	vec4 s = max(texelFetch(scal, id, 0), vec4(0.0));
	float dt = p.a.x;
	int kind = int(p.a.z + 0.5);
	if (kind == 0) {
		// 噴口只開 0.2 秒，流量隨時間與位置抖動，火舌才會前後斷開、左右分岔。
		float gust = smoothstep(0.21, 0.16, p.a.y) * smoothstep(0.30, 0.62, noise(vec3(q.xz * 8.0, p.a.y * 30.0) + p.a.w)) * 1.25;
		float jet = smoothstep(1.0, 0.35, length((q + vec3(0.0, 0.70, 0.0)) / vec3(0.24, 0.12, 0.24))) * gust;
		s = max(s, vec4(jet, jet * 0.05, jet, 0.0));
		v = mix(v, vec3(0.0, 8.5, 0.0) + swirl(q * 4.0 + p.a.y * 9.0) * 0.9, clamp(jet * 1.4, 0.0, 1.0));
	} else if (kind == 3) {
		// 立火的火床：又寬又扁，供燃一塊一塊跳動，一張圖裡就有好幾道高低不同的火舌。
		float gust = smoothstep(0.42, 0.72, noise(vec3(q.xz * 5.5, p.a.y * 3.2) + p.a.w)) * (0.7 + 0.9 * noise(vec3(q.xz * 3.0, p.a.y * 9.0) - p.a.w));
		float bed = smoothstep(1.0, 0.35, length((q + vec3(0.0, 0.70, 0.0)) / vec3(0.56, 0.10, 0.56))) * gust;
		s = max(s, vec4(bed, bed * 0.03, bed, 0.0));
		v = mix(v, vec3(0.0, 1.0, 0.0), bed * 0.5);
	}
	// 擴散火焰：燃料濃的芯缺氧燒得慢，和空氣交界處最旺，亮處才會是一絲一絲的。
	float burning = min(s.z, p.b.w * dt * s.z * (1.25 - s.z) * smoothstep(0.12, 0.4, s.x) + 0.02 * dt);
	s.z -= burning;
	s.x += burning * 1.15;
	s.y += burning * p.c.x;
	s.x *= exp(-p.b.z * dt * (0.55 + 1.3 * s.x));
	s.y *= exp(-p.d.y * dt);
	float body = clamp(s.x + s.y * 0.5, 0.0, 1.0);
	v.y += dt * (p.b.x * s.x - p.b.y * s.y);
	vec3 grad = vec3(w(id + ivec3(1,0,0)) - w(id - ivec3(1,0,0)), w(id + ivec3(0,1,0)) - w(id - ivec3(0,1,0)), w(id + ivec3(0,0,1)) - w(id - ivec3(0,0,1)));
	vec3 curl_v = texelFetch(curl, id, 0).xyz;
	v += dt * p.c.z * (128.0 / N) * cross(grad / (length(grad) + 1e-4), curl_v);
	v += dt * p.c.w * swirl(q * p.d.x * 0.5 + vec3(0.0, -p.a.y * 1.6, p.a.y * 0.9) + p.a.w) * body * 0.28;
	v *= exp(-p.d.z * dt);
	float edge = max(max(abs(q.x), abs(q.y)), abs(q.z));
	v *= 1.0 - smoothstep(0.90, 1.0, edge);
	s *= 1.0 - smoothstep(0.86, 0.98, edge);
	imageStore(dst_vel, id, vec4(v, burning / dt * p.c.y));
	imageStore(dst_scal, id, s);
}
"""

const DIVERGE := """
layout(set = 0, binding = 0) uniform sampler3D vel;
layout(set = 0, binding = 1, rgba16f) uniform writeonly image3D dst;
vec3 at(ivec3 q) {
	if (any(lessThan(q, ivec3(0))) || any(greaterThanEqual(q, ivec3(N)))) return vec3(0.0);
	return texelFetch(vel, q, 0).xyz;
}
void main() {
	ivec3 id = ivec3(gl_GlobalInvocationID);
	float div = at(id + ivec3(1,0,0)).x - at(id - ivec3(1,0,0)).x + at(id + ivec3(0,1,0)).y - at(id - ivec3(0,1,0)).y
		+ at(id + ivec3(0,0,1)).z - at(id - ivec3(0,0,1)).z;
	imageStore(dst, id, vec4(div * N * 0.25 - texelFetch(vel, id, 0).w, 0.0, 0.0, 0.0));
}
"""

const JACOBI_SRC := """
layout(set = 0, binding = 0) uniform sampler3D prs;
layout(set = 0, binding = 1) uniform sampler3D div;
layout(set = 0, binding = 2, rgba16f) uniform writeonly image3D dst;
float at(ivec3 q) {
	if (any(lessThan(q, ivec3(0))) || any(greaterThanEqual(q, ivec3(N)))) return 0.0;
	return texelFetch(prs, q, 0).x;
}
void main() {
	ivec3 id = ivec3(gl_GlobalInvocationID);
	float sum = at(id + ivec3(1,0,0)) + at(id - ivec3(1,0,0)) + at(id + ivec3(0,1,0)) + at(id - ivec3(0,1,0))
		+ at(id + ivec3(0,0,1)) + at(id - ivec3(0,0,1));
	float h = 2.0 / N;
	imageStore(dst, id, vec4((sum - texelFetch(div, id, 0).x * h) / 6.0, 0.0, 0.0, 0.0));
}
"""

## 壓力以「每格」為單位，存的是 p/h，避免半精度下溢。
const PROJECT := """
layout(set = 0, binding = 0) uniform sampler3D vel;
layout(set = 0, binding = 1) uniform sampler3D prs;
layout(set = 0, binding = 2, rgba16f) uniform writeonly image3D dst;
float at(ivec3 q) {
	if (any(lessThan(q, ivec3(0))) || any(greaterThanEqual(q, ivec3(N)))) return 0.0;
	return texelFetch(prs, q, 0).x;
}
void main() {
	ivec3 id = ivec3(gl_GlobalInvocationID);
	vec3 grad = vec3(at(id + ivec3(1,0,0)) - at(id - ivec3(1,0,0)), at(id + ivec3(0,1,0)) - at(id - ivec3(0,1,0)), at(id + ivec3(0,0,1)) - at(id - ivec3(0,0,1)));
	vec4 v = texelFetch(vel, id, 0);
	imageStore(dst, id, vec4(v.xyz - grad * 0.5, 0.0));
}
"""

## 每格往六個方向走到邊界，記下各方向光線穿得過多少。
const LIGHT := """
layout(set = 0, binding = 0) uniform sampler3D scal;
layout(set = 0, binding = 1, rgba16f) uniform writeonly image3D dst_a;
layout(set = 0, binding = 2, rgba16f) uniform writeonly image3D dst_b;
float sigma(vec3 uvw) {
	vec4 s = texture(scal, uvw);
	return p.e.x * (s.y + 0.10 * s.x);
}
float reach(vec3 uvw, vec3 dir) {
	float sum = 0.0;
	const float stride = 0.0203;
	for (int i = 1; i <= 26; i++) sum += sigma(uvw + dir * stride * (float(i) - 0.35));
	sum *= stride * 2.0;
	// 單次散射配一點多次散射，煙的暗面不會死黑。
	return 0.72 * exp(-sum) + 0.28 * exp(-sum * 0.24);
}
void main() {
	ivec3 id = ivec3(gl_GlobalInvocationID);
	vec3 uvw = (vec3(id) + 0.5) / N;
	vec4 s = texelFetch(scal, id, 0);
	float hot = smoothstep(0.24, 1.0, s.x);
	imageStore(dst_a, id, vec4(reach(uvw, vec3(1,0,0)), reach(uvw, vec3(-1,0,0)), reach(uvw, vec3(0,1,0)), reach(uvw, vec3(0,-1,0))));
	imageStore(dst_b, id, vec4(reach(uvw, vec3(0,0,1)), reach(uvw, vec3(0,0,-1)), sigma(uvw), hot * hot * p.e.y));
}
"""

## 正交投影成一格。+Z 朝鏡頭；每個像素 2×2 取樣。mode 0 寫入、1 與既有內容交疊（立火循環）。
const RENDER := """
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 0) uniform sampler3D lit_a;
layout(set = 0, binding = 1) uniform sampler3D lit_b;
layout(set = 0, binding = 2, rgba16f) uniform image2D out_a;
layout(set = 0, binding = 3, rgba16f) uniform image2D out_b;
void main() {
	ivec2 id = ivec2(gl_GlobalInvocationID.xy);
	vec4 a = vec4(0.0);
	vec4 b = vec4(0.0);
	for (int k = 0; k < 4; k++) {
		vec2 uv = (vec2(id) + vec2(k & 1, k >> 1) * 0.5 + 0.25) / float(CELL);
		uv.y = 1.0 - uv.y;
		float through = 1.0;
		float heat = 0.0;
		vec4 sa = vec4(0.0);
		vec2 sb = vec2(0.0);
		const int steps = 200;
		float dz = 2.0 / float(steps);
		for (int i = 0; i < steps; i++) {
			vec3 uvw = vec3(uv, 1.0 - (float(i) + 0.5) / float(steps));
			vec4 lb = texture(lit_b, uvw);
			float absorbed = 1.0 - exp(-lb.z * dz);
			sa += through * absorbed * texture(lit_a, uvw);
			sb += through * absorbed * lb.xy;
			heat += through * lb.w * dz;
			through *= 1.0 - absorbed;
		}
		float rim = max(abs(uv.x - 0.5), abs(uv.y - 0.5)) * 2.0;
		float keep = 1.0 - smoothstep(0.84, 0.95, rim);
		a += sa * keep * 0.25;
		b += vec4(sb, 1.0 - exp(-heat), 1.0 - through) * keep * 0.25;
	}
	ivec2 to = ivec2(p.e.zw) * CELL + id;
	if (p.d.w > 0.5) {
		a = mix(imageLoad(out_a, to), a, p.f.x);
		b = mix(imageLoad(out_b, to), b, p.f.x);
	}
	imageStore(out_a, to, a);
	imageStore(out_b, to, b);
}
"""

const VOLUME_FORMAT := RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT

var _rd: RenderingDevice
var _sampler: RID
var _kernels := {}
var _sets := {}
var _seq: Dictionary
var _kind := 0
var _time := 0.0
var _seed := 0.0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_rd = RenderingServer.create_local_rendering_device()
	if _rd == null:
		printerr("需要真實 GPU：請拿掉 --headless 再跑。")
		quit(2)
		return
	var started := Time.get_ticks_msec()
	var state := RDSamplerState.new()
	state.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	state.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	for axis in ["repeat_u", "repeat_v", "repeat_w"]:
		state.set(axis, RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_BORDER)
	state.border_color = RenderingDevice.SAMPLER_BORDER_COLOR_FLOAT_TRANSPARENT_BLACK
	_sampler = _rd.sampler_create(state)
	for item: Array in [["init", INIT], ["advect", ADVECT], ["correct", CORRECT], ["curl", CURL], ["react", REACT],
			["diverge", DIVERGE], ["jacobi", JACOBI_SRC], ["project", PROJECT], ["light", LIGHT], ["render", RENDER]]:
		var body: String = "#version 450\n#define N %d.0\n#define CELL %d\n" % [N, CELL]
		_kernels[item[0]] = _kernel(item[0], body + HEAD + ("" if item[0] == "render" else GRID) + item[1])
	if _kernels.values().any(func(k: Dictionary) -> bool: return k.is_empty()):
		quit(1)
		return
	var out_a := _image(COLUMNS * CELL, COLUMNS * CELL)
	var out_b := _image(COLUMNS * CELL, COLUMNS * CELL)
	for i in SEQUENCES.size():
		_simulate(i, out_a, out_b)
	var ok := _save(out_a, OUT_LIGHT) and _save(out_b, OUT_BODY)
	_preview()
	print("soft fx: %d 種 × %d 格，%.1f 秒" % [SEQUENCES.size(), FRAMES, (Time.get_ticks_msec() - started) / 1000.0])
	for rid: RID in _sets.values():
		if _rd.uniform_set_is_valid(rid):
			_rd.free_rid(rid)
	for kernel: Dictionary in _kernels.values():
		_rd.free_rid(kernel["shader"])
	for rid: RID in [out_a, out_b, _sampler]:
		_rd.free_rid(rid)
	_rd.free()
	quit(0 if ok else 1)


func _simulate(index: int, out_a: RID, out_b: RID) -> void:
	_seq = SEQUENCES[index]
	_kind = index
	_seed = 3.7 + index * 11.3
	_time = 0.0
	var vel: Array[RID] = [_volume(), _volume(), _volume(), _volume()]
	var scal: Array[RID] = [_volume(), _volume(), _volume(), _volume()]
	var prs: Array[RID] = [_volume(), _volume()]
	var div := _volume()
	var curl := _volume()
	var lit: Array[RID] = [_volume(), _volume()]
	var list := _rd.compute_list_begin()
	_grid(list, "init", [], [vel[0], scal[0]])
	_rd.compute_list_end()
	var dt := float(_seq["dt"])
	var from := float(_seq["from"])
	var span := (float(_seq["to"]) - from) / float(FRAMES - 1)
	var looped := float(_seq["loop"]) > 0.5
	var captures := FRAMES + (FRAMES / 2 if looped else 0)
	var next := 0
	while next < captures:
		list = _rd.compute_list_begin()
		_grid(list, "curl", [vel[0]], [curl])
		_grid(list, "react", [vel[0], scal[0], curl], [vel[1], scal[1]])
		_grid(list, "diverge", [vel[1]], [div])
		for i in JACOBI:
			_grid(list, "jacobi", [prs[i % 2], div], [prs[1 - i % 2]])
		_grid(list, "project", [vel[1], prs[0]], [vel[0]])
		# 先用無散度的速度搬運自己與溫度、煙塵，各走三趟 MacCormack。
		for field: Array in [scal, vel]:
			var source: RID = field[1] if field == scal else field[0]
			_grid(list, "advect", [vel[0], source], [field[2]], 1.0)
			_grid(list, "advect", [vel[0], field[2]], [field[3]], -1.0)
			_grid(list, "correct", [vel[0], source, field[2], field[3]], [field[0] if field == scal else field[1]])
		_rd.compute_list_end()
		vel = [vel[1], vel[0], vel[2], vel[3]]
		_time += dt
		if _time + 0.0001 >= from + span * next:
			_capture(index, next, looped, scal[0], lit, out_a, out_b)
			next += 1
		_rd.submit()
		_rd.sync()
	print("  ", _seq["name"], " 模擬 %.2f 秒" % _time)
	for tex: RID in vel + scal + prs + lit + ([div, curl] as Array[RID]):
		_rd.free_rid(tex)


func _capture(index: int, shot: int, looped: bool, scal: RID, lit: Array[RID], out_a: RID, out_b: RID) -> void:
	var list := _rd.compute_list_begin()
	_grid(list, "light", [scal], lit)
	var frame := shot % FRAMES
	var blend := 0.0
	if looped and shot >= FRAMES:
		# 循環接縫：結尾之後多算半段，淡入回開頭的格子。
		blend = 1.0 - float(shot - FRAMES + 1) / float(FRAMES / 2 + 1)
	var cell := Vector2(frame % COLUMNS, index * 2 + frame / COLUMNS)
	_bind(list, "render", [lit[0], lit[1]], [out_a, out_b], 1.0 if blend > 0.0 else 0.0, cell, blend)
	_rd.compute_list_dispatch(list, CELL / 8, CELL / 8, 1)
	_rd.compute_list_end()


func _grid(list: int, kernel: String, inputs: Array, outputs: Array, mode := 0.0) -> void:
	_bind(list, kernel, inputs, outputs, mode, Vector2.ZERO, 0.0)
	_rd.compute_list_dispatch(list, N / 8, N / 8, N / 8)
	_rd.compute_list_add_barrier(list)


func _bind(list: int, kernel: String, inputs: Array, outputs: Array, mode: float, cell: Vector2, blend: float) -> void:
	var k: Dictionary = _kernels[kernel]
	_rd.compute_list_bind_compute_pipeline(list, k["pipe"])
	_rd.compute_list_bind_uniform_set(list, _uniforms(kernel, inputs, outputs), 0)
	var data := PackedFloat32Array([_seq["dt"], _time, _kind, _seed,
		_seq["buoyancy"], _seq["weight"], _seq["cool"], _seq["burn"],
		_seq["soot"], _seq["expand"], _seq["confine"], _seq["turb"],
		_seq["turb_freq"], _seq["fade"], _seq["drag"], mode,
		_seq["sigma"], _seq["glow"], cell.x, cell.y,
		blend, 0.0, 0.0, 0.0]).to_byte_array()
	_rd.compute_list_set_push_constant(list, data, data.size())


func _uniforms(kernel: String, inputs: Array, outputs: Array) -> RID:
	var key := kernel
	for rid: RID in inputs + outputs:
		key += ":%d" % rid.get_id()
	if _sets.has(key) and _rd.uniform_set_is_valid(_sets[key]):
		return _sets[key]
	var list: Array[RDUniform] = []
	for i in inputs.size() + outputs.size():
		var u := RDUniform.new()
		u.binding = i
		if i < inputs.size():
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
			u.add_id(_sampler)
			u.add_id(inputs[i])
		else:
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
			u.add_id(outputs[i - inputs.size()])
		list.append(u)
	_sets[key] = _rd.uniform_set_create(list, _kernels[kernel]["shader"], 0)
	return _sets[key]


func _kernel(label: String, source: String) -> Dictionary:
	var src := RDShaderSource.new()
	src.source_compute = source
	var spirv := _rd.shader_compile_spirv_from_source(src)
	if not spirv.compile_error_compute.is_empty():
		printerr("kernel ", label, "：", spirv.compile_error_compute)
		return {}
	var shader := _rd.shader_create_from_spirv(spirv)
	return {"shader": shader, "pipe": _rd.compute_pipeline_create(shader)}


func _volume() -> RID:
	var f := RDTextureFormat.new()
	f.texture_type = RenderingDevice.TEXTURE_TYPE_3D
	f.width = N
	f.height = N
	f.depth = N
	f.format = VOLUME_FORMAT
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT \
		| RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	var tex := _rd.texture_create(f, RDTextureView.new())
	_rd.texture_clear(tex, Color(0, 0, 0, 0), 0, 1, 0, 1)
	return tex


func _image(width: int, height: int) -> RID:
	var f := RDTextureFormat.new()
	f.width = width
	f.height = height
	f.format = VOLUME_FORMAT
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT \
		| RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	var tex := _rd.texture_create(f, RDTextureView.new())
	_rd.texture_clear(tex, Color(0, 0, 0, 0), 0, 1, 0, 1)
	return tex


func _save(tex: RID, path: String) -> bool:
	var size := COLUMNS * CELL
	var img := Image.create_from_data(size, size, false, Image.FORMAT_RGBAH, _rd.texture_get_data(tex, 0))
	img.convert(Image.FORMAT_RGBA8)
	var err := img.save_png(path)
	if err != OK:
		printerr("無法寫入 ", path, "：", error_string(err))
	return err == OK


## 用跟遊戲相同的色階與六向光公式上色，貼在中灰底上看形狀。
func _preview() -> void:
	var light := Image.load_from_file(ProjectSettings.globalize_path(OUT_LIGHT))
	var body := Image.load_from_file(ProjectSettings.globalize_path(OUT_BODY))
	light.resize(1024, 1024)
	body.resize(1024, 1024)
	var out := Image.create_empty(light.get_width(), light.get_height(), false, Image.FORMAT_RGB8)
	for y in out.get_height():
		for x in out.get_width():
			var a := light.get_pixel(x, y)
			var b := body.get_pixel(x, y)
			var lit := a.g * 0.30 + a.b * 0.60 + b.r * 0.30 + a.r * 0.08
			var smoke := Color(0.42, 0.40, 0.42) * lit
			var h := b.b
			var g := lerpf(2.5, 0.30, h)
			var k := smoothstep(0.02, 0.85, h) * 1.9
			var fire := Color(k, pow(0.42, g) * k, pow(0.09, g) * k)
			var back := 0.045 if (x / 16 + y / 16) % 2 == 0 else 0.06
			var c := Color(back, back, back) * (1.0 - b.a) + smoke + fire
			c = Color(1.0 - exp(-c.r * 1.35), 1.0 - exp(-c.g * 1.35), 1.0 - exp(-c.b * 1.35))
			out.set_pixel(x, y, c.linear_to_srgb())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PREVIEW.get_base_dir()))
	out.save_png(PREVIEW)
