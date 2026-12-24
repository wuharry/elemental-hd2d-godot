extends SceneTree
## godot --path . --resolution 320x200 --script res://tools/gen_soft_water.gd
## 法術的水序列幀（BLUEPRINT 第 2 節法術例外）。用 GPU 跑 MLS-MPM 液體模擬再投影成圖，要真實顯示卡，不能加 --headless。
## 產出 res://assets/fx/soft_water.png（2048×2048，每格 256×256，每種兩列共 16 格）：
##   R、G 表面朝向（右、上），B 厚度，A 覆蓋率。厚度接近 0 而有覆蓋的地方是飛沫。
## 圖裡只有形狀。折射、反光與顏色由 fx_soft.gdshaderinc 依遊戲裡真正的燈算出來（A4：貼圖不畫光影）。
## 預覽圖輸出 test_output/soft_water_preview.png，不入 Git。

const OUT := "res://assets/fx/soft_water.png"
const PREVIEW := "res://test_output/soft_water_preview.png"
## 模擬格數、投影用的密度格數、粒子上限。
const N := 160
const R := 256
const CELL := 256
const COLUMNS := 8
const FRAMES := 16
const MAX_PARTICLES := 1600000
## 遊戲鏡頭的俯角；水花與水柱照這個角度投影，才看得見皇冠的開口。
const PITCH := 33.0

## 速度單位是「格／單位時間」。from、to 是擷取的時間範圍；tension 是把散開的水拉回水絲與水滴的力道。
const SEQUENCES := [
	# 水舌：一段飛行中的水。圖的上方是行進方向，迎風面把表層往後剝成水絲與水滴。
	{"name": "jet", "from": 1.0, "to": 27.0, "dt": 0.05, "gravity": 0.0, "stiffness": 80.0, "viscosity": 0.03, "tension": 3.2,
		"wind": 3.6, "drag": 0.15, "churn": 1.0, "pitch": 0.0, "iso": 0.30, "pivot": 0.5},
	# 皇冠水花：水團砸進薄水層，邊緣掀起一圈水膜再裂成水滴。
	{"name": "crown", "from": 1.5, "to": 35.0, "dt": 0.05, "gravity": 0.15, "stiffness": 90.0, "viscosity": 0.03, "tension": 6.0,
		"wind": 0.0, "drag": 0.0, "churn": 1.3, "pitch": PITCH, "iso": 0.26, "pivot": 0.74},
	# 噴濺：水柱正面撞上目標，往四周攤成水膜，再被重力拉下來。
	{"name": "burst", "from": 2.0, "to": 13.5, "dt": 0.05, "gravity": 0.11, "stiffness": 90.0, "viscosity": 0.03, "tension": 6.0,
		"wind": 0.0, "drag": 0.0, "churn": 1.0, "pitch": 0.0, "iso": 0.24, "pivot": 0.46},
	# 水柱：由地面竄起，拉長、斷開、落回原地。
	{"name": "spout", "from": 1.5, "to": 44.0, "dt": 0.05, "gravity": 0.17, "stiffness": 80.0, "viscosity": 0.04, "tension": 6.0,
		"wind": 0.0, "drag": 0.0, "churn": 0.7, "pitch": PITCH, "iso": 0.28, "pivot": 0.86},
]

const HEAD := """
layout(push_constant, std430) uniform Params {
	vec4 a; // dt, time, sequence, seed
	vec4 b; // gravity, stiffness, viscosity, count
	vec4 c; // wind, drag, churn, pass
	vec4 d; // pitch (rad), iso, frame x, frame y
	vec4 e; // pivot, clear offset, tension, unused
} p;
const float REST = 8.0;
const float FLOOR = 14.0;
const float FP = 1048576.0;
const float C = N * 0.5;
struct Particle { vec4 pos; vec4 vel; vec4 c0; vec4 c1; vec4 c2; };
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
	return (noise(q) - 0.5) + 0.5 * (noise(q * 2.03 + 17.1) - 0.5) + 0.25 * (noise(q * 4.1 + 5.7) - 0.5);
}
vec3 potential(vec3 q) {
	return vec3(fbm(q), fbm(q + 41.7), fbm(q - 23.9));
}
vec3 swirl(vec3 q) {
	const float h = 0.05;
	vec3 x = potential(q + vec3(h,0,0)) - potential(q - vec3(h,0,0));
	vec3 y = potential(q + vec3(0,h,0)) - potential(q - vec3(0,h,0));
	vec3 z = potential(q + vec3(0,0,h)) - potential(q - vec3(0,0,h));
	return vec3(y.z - z.y, z.x - x.z, x.y - y.x) / (2.0 * h);
}
int slot(ivec3 q) {
	return (q.x + q.y * int(N) + q.z * int(N) * int(N)) * 4;
}
"""

const PARTS := """
layout(set = 0, binding = 0, std430) restrict buffer Parts { Particle parts[]; };
"""

## 每格撒 8 顆，落在形狀內的才留下。形狀與初速就是各種水花的差別。
const INIT := """
layout(local_size_x = 4, local_size_y = 4, local_size_z = 4) in;
layout(set = 0, binding = 1, std430) restrict buffer Count { int total; };
void main() {
	ivec3 id = ivec3(gl_GlobalInvocationID);
	int kind = int(p.a.z + 0.5);
	float seed = p.a.w;
	for (int k = 0; k < 8; k++) {
		vec3 jitter = vec3(hash(vec3(id) + float(k) * 7.1), hash(vec3(id.yzx) + float(k) * 3.7 + 9.0), hash(vec3(id.zxy) + float(k) * 5.3 + 21.0));
		vec3 x = vec3(id) + (vec3(k & 1, (k >> 1) & 1, k >> 2) + jitter) * 0.5;
		vec3 q = x - vec3(C);
		vec3 v = vec3(0.0);
		float tag = 1.0;
		bool inside = false;
		if (kind == 0) {
			// 前頭鈍、尾巴細的一段水，表面先有起伏。
			float u = (q.y - 4.0) / 50.0;
			float r = 14.0 * sqrt(max(1.0 - u * u, 0.0)) * mix(0.30, 1.0, smoothstep(-1.0, 0.45, u));
			r *= 1.0 + 0.45 * fbm(vec3(x.x * 0.05, x.y * 0.06, x.z * 0.05) + seed);
			vec2 bend = vec2(noise(vec3(x.y * 0.022, seed, 1.0)), noise(vec3(x.y * 0.022, seed, 7.0))) * 10.0 - 5.0;
			inside = abs(u) < 1.0 && length(q.xz - bend) < r;
			// 沿行進方向拉長的亂流：水會分成一縷一縷，不是碎成一塊一塊。
			v = swirl(vec3(x.x * 0.085, x.y * 0.028, x.z * 0.085) + seed) * vec3(0.9, 1.6, 0.9) * p.c.z;
			v.y += u * 0.8;
			v.xz += (q.xz - bend) * 0.030;
		} else if (kind == 1) {
			float film = FLOOR + 1.6;
			vec3 drop = x - vec3(C, film + 11.0, C);
			float lump = 9.0 * (1.0 + 0.5 * fbm(normalize(drop + 1e-3) * 2.6 + seed));
			if (length(drop) < lump) {
				inside = true;
				v = vec3(0.0, -6.6, 0.0) + swirl(x * 0.13 + seed) * 0.8 * p.c.z;
			} else if (x.y > FLOOR && x.y < film + 2.4 * noise(vec3(x.xz * 0.16, seed)) && length(q.xz) < 46.0) {
				inside = true;
				// 還沒被攪動的水層不畫出來，濺起來才看得到。
				tag = 0.0;
			}
		} else if (kind == 2) {
			// 往畫面深處射的水柱，撞上中間的圓盤。
			vec2 aim = q.xy + vec2(2.0 * fbm(vec3(x.z * 0.09, seed, 2.0)), 2.0 * fbm(vec3(x.z * 0.09, seed, 5.0)));
			float r = 7.5 * (1.0 + 0.6 * fbm(vec3(aim * 0.14, x.z * 0.08) + seed));
			inside = q.z > 6.0 && q.z < 34.0 && length(aim) < r;
			v = vec3(0.0, 0.35, -4.9) + swirl(x * 0.12 + seed) * 1.2 * p.c.z;
		} else {
			float h = (x.y - FLOOR) / 40.0;
			float r = 11.5 * (1.0 - 0.35 * h) * (1.0 + 0.5 * fbm(vec3(x.xz * 0.08, x.y * 0.05) + seed));
			inside = h > 0.0 && h < 1.0 && length(q.xz) < r;
			// 每一股的衝勁不同，竄起後會分成幾道高低不一的水舌。
			v = vec3(0.0, 0.5 + h * (3.0 + 3.6 * noise(vec3(x.xz * 0.13, seed))), 0.0) + vec3(q.x, 0.0, q.z) * 0.028 * h
				+ swirl(vec3(x.x * 0.13, x.y * 0.05, x.z * 0.13) + seed) * 0.8 * p.c.z;
		}
		if (!inside) continue;
		int at = atomicAdd(total, 1);
		if (at >= int(MAX_PARTICLES)) return;
		parts[at] = Particle(vec4(x, tag), vec4(v, 0.0), vec4(0.0), vec4(0.0), vec4(0.0));
	}
}
"""

const CLEAR := """
layout(local_size_x = 256) in;
layout(set = 0, binding = 0, std430) restrict writeonly buffer Grid { int grid[]; };
void main() { grid[gl_GlobalInvocationID.x + uint(p.e.y)] = 0; }
"""

## 粒子到格點。第一趟累加質量與動量；第二趟由密度求壓力，把壓力差寫成動量。擠壓時強推、稀薄時輕拉。
const TO_GRID := """
layout(local_size_x = 256) in;
layout(set = 0, binding = 1, std430) coherent restrict buffer Grid { int grid[]; };
void main() {
	uint i = gl_GlobalInvocationID.x;
	if (i >= uint(p.b.w)) return;
	Particle a = parts[i];
	if (a.pos.w < -0.5) return;
	ivec3 base = ivec3(floor(a.pos.xyz - 0.5));
	vec3 fx = a.pos.xyz - vec3(base);
	vec3 w[3] = vec3[3](0.5 * (1.5 - fx) * (1.5 - fx), 0.75 - (fx - 1.0) * (fx - 1.0), 0.5 * (fx - 0.5) * (fx - 0.5));
	mat3 spin = mat3(a.c0.xyz, a.c1.xyz, a.c2.xyz);
	mat3 push = mat3(0.0);
	bool second = p.c.w > 0.5;
	if (second) {
		float density = 0.0;
		for (int k = 0; k < 27; k++) {
			ivec3 o = ivec3(k % 3, (k / 3) % 3, k / 9);
			density += w[o.x].x * w[o.y].y * w[o.z].z * float(grid[slot(base + o) + 3]) / FP;
		}
		density = max(density, 0.05);
		float full = density / REST;
		// 稀薄處改成輕輕互拉，水膜破掉後會縮成水絲與水滴，不會散成霧。
		float pressure = full > 1.0 ? p.b.y * (pow(full, 5.0) - 1.0) : -p.e.z * (1.0 - full) * smoothstep(0.03, 0.35, full);
		mat3 stress = mat3(-pressure) + p.b.z * REST * (spin + transpose(spin));
		push = -4.0 / density * p.a.x * stress;
		parts[i].vel.w = density;
	}
	for (int k = 0; k < 27; k++) {
		ivec3 o = ivec3(k % 3, (k / 3) % 3, k / 9);
		float weight = w[o.x].x * w[o.y].y * w[o.z].z;
		vec3 off = vec3(o) - fx;
		int at = slot(base + o);
		vec3 m = second ? weight * (push * off) : weight * (a.vel.xyz + spin * off);
		ivec3 fixed_m = ivec3(m * FP);
		atomicAdd(grid[at], fixed_m.x);
		atomicAdd(grid[at + 1], fixed_m.y);
		atomicAdd(grid[at + 2], fixed_m.z);
		if (!second) atomicAdd(grid[at + 3], int(weight * FP));
	}
}
"""

## 格點速度：重力與邊界。噴濺撞的是一個小圓盤，水柱與水花的地面留一點摩擦。
const ON_GRID := """
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
layout(set = 0, binding = 0, std430) restrict buffer Grid { int grid[]; };
void main() {
	ivec3 id = ivec3(gl_GlobalInvocationID);
	int at = slot(id);
	float mass = float(grid[at + 3]) / FP;
	if (mass <= 1e-5) return;
	vec3 v = vec3(grid[at], grid[at + 1], grid[at + 2]) / FP / mass;
	v.y -= p.b.x * p.a.x;
	int kind = int(p.a.z + 0.5);
	if ((kind == 1 || kind == 3) && float(id.y) < FLOOR + 0.5) {
		v.y = max(v.y, 0.0);
		v.xz *= 1.0 - 0.03 * p.a.x;
	}
	if (kind == 2) {
		vec3 q = vec3(id) - vec3(C);
		float bump = 1.6 * noise(vec3(q.xy * 0.22, 3.0));
		if (length(q.xy) < 15.0 && q.z < 2.0 + bump && q.z > -7.0) {
			v.z = max(v.z, 0.0);
		}
	}
	v = clamp(v, vec3(-14.0), vec3(14.0));
	grid[at] = int(v.x * FP);
	grid[at + 1] = int(v.y * FP);
	grid[at + 2] = int(v.z * FP);
}
"""

const TO_PARTS := """
layout(local_size_x = 256) in;
layout(set = 0, binding = 1, std430) restrict readonly buffer Grid { int grid[]; };
void main() {
	uint i = gl_GlobalInvocationID.x;
	if (i >= uint(p.b.w)) return;
	Particle a = parts[i];
	if (a.pos.w < -0.5) return;
	ivec3 base = ivec3(floor(a.pos.xyz - 0.5));
	vec3 fx = a.pos.xyz - vec3(base);
	vec3 w[3] = vec3[3](0.5 * (1.5 - fx) * (1.5 - fx), 0.75 - (fx - 1.0) * (fx - 1.0), 0.5 * (fx - 0.5) * (fx - 0.5));
	vec3 v = vec3(0.0);
	mat3 spin = mat3(0.0);
	for (int k = 0; k < 27; k++) {
		ivec3 o = ivec3(k % 3, (k / 3) % 3, k / 9);
		float weight = w[o.x].x * w[o.y].y * w[o.z].z;
		int at = slot(base + o);
		vec3 g = weight * vec3(grid[at], grid[at + 1], grid[at + 2]) / FP;
		v += g;
		spin += outerProduct(g, vec3(o) - fx);
	}
	spin *= 4.0;
	// 空氣只碰得到表層與散開的水：越稀的粒子越容易被風帶走。
	float exposed = 1.0 - smoothstep(0.25, 0.85, a.vel.w / REST);
	if (p.c.x > 0.0) {
		vec3 gust = vec3(0.0, -p.c.x, 0.0) + swirl(a.pos.xyz * 0.05 + vec3(0.0, p.a.y * 0.12, p.a.w)) * 1.6;
		v += (gust - v) * exposed * (1.0 - exp(-p.c.y * p.a.x));
	}
	a.vel.xyz = v;
	a.pos.xyz += v * p.a.x;
	if (a.pos.w >= 0.0) a.pos.w = max(a.pos.w, smoothstep(0.35, 1.3, length(v)));
	a.c0 = vec4(spin[0], 0.0);
	a.c1 = vec4(spin[1], 0.0);
	a.c2 = vec4(spin[2], 0.0);
	if (any(lessThan(a.pos.xyz, vec3(3.0))) || any(greaterThan(a.pos.xyz, vec3(N - 4.0)))) a.pos.w = -1.0;
	parts[i] = a;
}
"""

## 重建水面用的密度，比模擬格細。
const SPLAT := """
layout(local_size_x = 256) in;
layout(set = 0, binding = 1, std430) coherent restrict buffer Field { int field[]; };
void main() {
	uint i = gl_GlobalInvocationID.x;
	if (i >= uint(p.b.w)) return;
	vec4 a = parts[i].pos;
	if (a.w <= 0.02) return;
	vec3 x = a.xyz * R / N;
	ivec3 base = ivec3(floor(x - 0.5));
	vec3 fx = x - vec3(base);
	vec3 w[3] = vec3[3](0.5 * (1.5 - fx) * (1.5 - fx), 0.75 - (fx - 1.0) * (fx - 1.0), 0.5 * (fx - 0.5) * (fx - 0.5));
	for (int k = 0; k < 27; k++) {
		ivec3 o = ivec3(k % 3, (k / 3) % 3, k / 9);
		ivec3 q = clamp(base + o, ivec3(0), ivec3(R - 1.0));
		atomicAdd(field[q.x + q.y * int(R) + q.z * int(R) * int(R)], int(w[o.x].x * w[o.y].y * w[o.z].z * a.w * 65536.0));
	}
}
"""

const RESOLVE := """
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
layout(set = 0, binding = 0, std430) restrict readonly buffer Field { int field[]; };
layout(set = 0, binding = 1, r16f) uniform writeonly image3D dst;
void main() {
	ivec3 q = ivec3(gl_GlobalInvocationID);
	float whole = REST * (N / R) * (N / R) * (N / R);
	imageStore(dst, q, vec4(float(field[q.x + q.y * int(R) + q.z * int(R) * int(R)]) / 65536.0 / whole));
}
"""

const BLUR := """
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
layout(set = 0, binding = 0) uniform sampler3D src;
layout(set = 0, binding = 1, r16f) uniform writeonly image3D dst;
void main() {
	ivec3 q = ivec3(gl_GlobalInvocationID);
	float sum = 0.0;
	// 八個半格取樣等於 2×2×2 的三線性平均，做兩趟就把粒子的顆粒感磨平。
	for (int k = 0; k < 8; k++) {
		vec3 o = vec3(k & 1, (k >> 1) & 1, k >> 2) - 0.5;
		sum += texture(src, (vec3(q) + 0.5 + o) / R).r;
	}
	imageStore(dst, q, vec4(sum * 0.125));
}
"""

const RENDER := """
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 0) uniform sampler3D rho;
layout(set = 0, binding = 1, rgba16f) uniform writeonly image2D dst;
float at(vec3 x) { return texture(rho, x / N + 0.5 / R).r; }
void main() {
	ivec2 id = ivec2(gl_GlobalInvocationID.xy);
	float cs = cos(p.d.x);
	float sn = sin(p.d.x);
	vec3 right = vec3(1.0, 0.0, 0.0);
	vec3 up = vec3(0.0, cs, -sn);
	vec3 into = vec3(0.0, -sn, -cs);
	// 俯視的水花以落點為準，其餘以體積中心為準。
	vec3 pivot = p.d.x > 0.01 ? vec3(C, FLOOR, C) : vec3(C);
	float iso = p.d.y;
	const int S = 3;
	vec3 normal = vec3(0.0);
	float hits = 0.0;
	float thick = 0.0;
	float spray = 0.0;
	for (int k = 0; k < S * S; k++) {
		vec2 uv = (vec2(id) + (vec2(k % S, k / S) + 0.5) / float(S)) / float(CELL);
		vec3 from = pivot + right * (uv.x - 0.5) * N + up * (p.e.x - uv.y) * N - into * N * 0.95;
		bool struck = false;
		float before = 0.0;
		float deep = 0.0;
		float mist = 0.0;
		const float stride = 0.45;
		for (int i = 0; i < int(N * 1.9 / stride); i++) {
			vec3 x = from + into * (float(i) * stride);
			if (any(lessThan(x, vec3(0.0))) || any(greaterThan(x, vec3(N)))) continue;
			float d = at(x);
			if (d > iso) {
				deep += stride;
				if (!struck) {
					struck = true;
					vec3 y = x - into * stride * (d - iso) / max(d - before, 1e-4);
					const float h = 0.9;
					vec3 g = vec3(at(y + vec3(h,0,0)) - at(y - vec3(h,0,0)), at(y + vec3(0,h,0)) - at(y - vec3(0,h,0)), at(y + vec3(0,0,h)) - at(y - vec3(0,0,h)));
					vec3 n = -normalize(g + 1e-6);
					normal += vec3(dot(n, right), dot(n, up), max(dot(n, -into), 0.05));
				}
			} else {
				mist += d * stride;
			}
			before = d;
		}
		hits += struck ? 1.0 : 0.0;
		thick += deep;
		spray += struck ? 0.0 : 1.0 - exp(-mist * 1.1);
	}
	float inv = 1.0 / float(S * S);
	vec2 n = hits > 0.0 ? normalize(normal).xy : vec2(0.0);
	vec2 edge = abs(vec2(id) + 0.5 - float(CELL) * 0.5) / (float(CELL) * 0.5);
	float keep = 1.0 - smoothstep(0.86, 0.96, max(edge.x, edge.y));
	float body = hits > 0.0 ? thick / hits : 0.0;
	imageStore(dst, ivec2(p.d.zw) * CELL + id, vec4(n * 0.5 + 0.5, 1.0 - exp(-body / 14.0), (hits + spray) * inv * keep));
}
"""

var _rd: RenderingDevice
var _sampler: RID
var _kernels := {}
var _sets := {}
var _seq: Dictionary
var _index := 0
var _time := 0.0
var _count := 0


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
	_sampler = _rd.sampler_create(state)
	var defines := "#version 450\n#define N %d.0\n#define R %d.0\n#define CELL %d\n#define MAX_PARTICLES %d\n" % [N, R, CELL, MAX_PARTICLES]
	for item: Array in [["init", PARTS + INIT], ["clear", CLEAR], ["to_grid", PARTS + TO_GRID], ["on_grid", ON_GRID], ["to_parts", PARTS + TO_PARTS],
			["splat", PARTS + SPLAT], ["resolve", RESOLVE], ["blur", BLUR], ["render", RENDER]]:
		_kernels[item[0]] = _kernel(item[0], defines + HEAD + item[1])
	if _kernels.values().any(func(k: Dictionary) -> bool: return k.is_empty()):
		quit(1)
		return
	var f := RDTextureFormat.new()
	f.width = COLUMNS * CELL
	f.height = COLUMNS * CELL
	f.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	var out := _rd.texture_create(f, RDTextureView.new())
	_rd.texture_clear(out, Color(0.5, 0.5, 0, 0), 0, 1, 0, 1)
	var only := OS.get_environment("WATER_ONLY")
	for i in SEQUENCES.size():
		if only == "" or only.contains(SEQUENCES[i]["name"]):
			_simulate(i, out)
	var img := Image.create_from_data(COLUMNS * CELL, COLUMNS * CELL, false, Image.FORMAT_RGBAH, _rd.texture_get_data(out, 0))
	img.convert(Image.FORMAT_RGBA8)
	var target := OUT if only == "" else PREVIEW.replace("preview", "partial")
	var err := img.save_png(target)
	if err != OK:
		printerr("無法寫入 ", target, "：", error_string(err))
	_preview(img)
	print("soft water: %d 種 × %d 格，%.1f 秒" % [SEQUENCES.size(), FRAMES, (Time.get_ticks_msec() - started) / 1000.0])
	for rid: RID in _sets.values():
		if _rd.uniform_set_is_valid(rid):
			_rd.free_rid(rid)
	for kernel: Dictionary in _kernels.values():
		_rd.free_rid(kernel["shader"])
	_rd.free_rid(out)
	_rd.free_rid(_sampler)
	_rd.free()
	quit(0 if err == OK else 1)


func _simulate(index: int, out: RID) -> void:
	_seq = SEQUENCES[index]
	_index = index
	_time = 0.0
	var parts := _rd.storage_buffer_create(MAX_PARTICLES * 80)
	var grid := _rd.storage_buffer_create(N * N * N * 16)
	var field := _rd.storage_buffer_create(R * R * R * 4)
	var counter := _rd.storage_buffer_create(4, PackedInt32Array([0]).to_byte_array())
	var soft := [_volume(), _volume()]
	var list := _rd.compute_list_begin()
	_dispatch(list, "init", [parts, counter], Vector3i(N / 4, N / 4, N / 4))
	_rd.compute_list_end()
	_rd.submit()
	_rd.sync()
	_count = mini(_rd.buffer_get_data(counter).to_int32_array()[0], MAX_PARTICLES)
	var groups := Vector3i(ceili(_count / 256.0), 1, 1)
	var span := (float(_seq["to"]) - float(_seq["from"])) / float(FRAMES - 1)
	var next := 0
	var steps := 0
	while next < FRAMES:
		list = _rd.compute_list_begin()
		for k in 8:
			_dispatch(list, "clear", [grid], Vector3i(N * N * N * 4 / 256, 1, 1))
			_dispatch(list, "to_grid", [parts, grid], groups, 0.0)
			_dispatch(list, "to_grid", [parts, grid], groups, 1.0)
			_dispatch(list, "on_grid", [grid], Vector3i(N / 8, N / 8, N / 8))
			_dispatch(list, "to_parts", [parts, grid], groups)
			_time += float(_seq["dt"])
			steps += 1
			if _time + 0.0001 >= float(_seq["from"]) + span * next:
				_dispatch(list, "clear", [field], Vector3i(R * R * R / 256 / 8, 1, 1), 0.0, 8)
				_dispatch(list, "splat", [parts, field], groups)
				_dispatch(list, "resolve", [field, soft[0]], Vector3i(R / 8, R / 8, R / 8))
				_dispatch(list, "blur", [soft[0], soft[1]], Vector3i(R / 8, R / 8, R / 8))
				_dispatch(list, "blur", [soft[1], soft[0]], Vector3i(R / 8, R / 8, R / 8))
				_dispatch(list, "render", [soft[0], out], Vector3i(CELL / 8, CELL / 8, 1), 0.0, 1,
					Vector2(next % COLUMNS, _index * 2 + next / COLUMNS))
				next += 1
				break
		_rd.compute_list_end()
		_rd.submit()
		_rd.sync()
	print("  %s：%d 顆、%d 步、模擬時間 %.1f" % [_seq["name"], _count, steps, _time])
	for rid: RID in [parts, grid, field, counter] + soft:
		_rd.free_rid(rid)


## 群組數超過硬體上限的清除拆成幾段做。
func _dispatch(list: int, kernel: String, bound: Array, groups: Vector3i, mode := 0.0, times := 1, cell := Vector2.ZERO) -> void:
	var k: Dictionary = _kernels[kernel]
	_rd.compute_list_bind_compute_pipeline(list, k["pipe"])
	_rd.compute_list_bind_uniform_set(list, _uniforms(kernel, bound), 0)
	for part in times:
		var data := PackedFloat32Array([_seq["dt"], _time, _index, 5.3 + _index * 9.7,
			_seq["gravity"], _seq["stiffness"], _seq["viscosity"], _count,
			_seq["wind"], _seq["drag"], _seq["churn"], mode,
			deg_to_rad(_seq["pitch"]), _seq["iso"], cell.x, cell.y,
			_seq["pivot"], part * groups.x * 256.0, _seq["tension"], 0.0]).to_byte_array()
		_rd.compute_list_set_push_constant(list, data, data.size())
		_rd.compute_list_dispatch(list, groups.x, groups.y, groups.z)
	_rd.compute_list_add_barrier(list)


func _uniforms(kernel: String, bound: Array) -> RID:
	var key := kernel
	for rid: RID in bound:
		key += ":%d" % rid.get_id()
	if _sets.has(key) and _rd.uniform_set_is_valid(_sets[key]):
		return _sets[key]
	var sampled := {"blur": 0, "render": 0}
	var image := {"resolve": 1, "blur": 1, "render": 1}
	var list: Array[RDUniform] = []
	for i in bound.size():
		var u := RDUniform.new()
		u.binding = i
		if sampled.get(kernel, -1) == i:
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
			u.add_id(_sampler)
		elif image.get(kernel, -1) == i:
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		else:
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.add_id(bound[i])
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
	f.width = R
	f.height = R
	f.depth = R
	f.format = RenderingDevice.DATA_FORMAT_R16_SFLOAT
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	return _rd.texture_create(f, RDTextureView.new())


## 用接近遊戲裡的算法上色，墊在棋盤格上看形狀與折射。
func _preview(img: Image) -> void:
	var src: Image = img.duplicate()
	src.resize(1024, 1024, Image.INTERPOLATE_BILINEAR)
	var out := Image.create_empty(1024, 1024, false, Image.FORMAT_RGB8)
	var key := Vector3(-0.45, 0.65, 0.62).normalized()
	var half := (key + Vector3(0, 0, 1)).normalized()
	for y in 1024:
		for x in 1024:
			var t := src.get_pixel(x, y)
			var nx := t.r * 2.0 - 1.0
			var ny := t.g * 2.0 - 1.0
			var n := Vector3(nx, ny, sqrt(maxf(1.0 - nx * nx - ny * ny, 0.0)))
			var sx := x + int(nx * 9.0)
			var sy := y - int(ny * 9.0)
			var checker := 0.16 if (sx / 16 + sy / 16) % 2 == 0 else 0.24
			var ground := Color(checker * 1.25, checker * 0.8, checker * 0.55)
			var deep := Color(0.10, 0.42, 0.72).lerp(Color(0.02, 0.16, 0.42), t.b)
			var rim := pow(1.0 - n.z, 3.0)
			var body := ground.lerp(deep, 0.30 + 0.5 * t.b)
			body += Color(0.45, 0.75, 0.95) * rim * 0.8
			body += Color.WHITE * (pow(maxf(n.dot(half), 0.0), 60.0) * 1.4 + maxf(n.dot(key), 0.0) * 0.10)
			if t.b < 0.04:
				body = Color(0.62, 0.78, 0.90)
			var plain := 0.16 if (x / 16 + y / 16) % 2 == 0 else 0.24
			var c := Color(plain * 1.25, plain * 0.8, plain * 0.55).lerp(body, t.a)
			out.set_pixel(x, y, Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0)).linear_to_srgb())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PREVIEW.get_base_dir()))
	out.save_png(PREVIEW)
