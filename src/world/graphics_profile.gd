class_name GraphicsProfile
extends Resource
## 雙平台畫質與特效設定單一來源（Forward+ / Mobile / Compatibility）。
## 集中管理環境後製、陰影分級、平面水反比例、粒子降載與安全 HDR 上限（<= 1.95），
## 讓 TimeOfDay、WaterReflection 與 SpellFx 共用同一份平台判斷，不各自硬寫分支。

## 32 px/m 世界中 1 個體素像素的公尺寬度（BLUEPRINT A1）。
const VOXEL_PIXEL_SIZE := 1.0 / 32.0
## 細碎戰鬥火花專用視覺層（Layer 6 = 32）：主鏡頭可見，WaterReflection（CULL_MASK = 1|2|8）自動剔除。
const VFX_SPARK_LAYER := 1 << 5
## Mobile R10G10B10A2 動態範圍上限為 2.0，統一壓在 1.95 以內避免泛光截斷與色塊死白。
const MAX_HDR := 1.95

@export var render_method := "forward_plus"
@export var is_mobile := false
@export var supports_gpu_particles := true

## 場景光影與後製分級（由 TimeOfDay 讀取）
@export var ssao_enabled := true
@export var ssil_enabled := true
@export var ssr_enabled := true
@export var volumetric_fog_enabled := true
@export var directional_shadow_mode := DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
@export var water_reflection_scale := 0.5

## 法術絲帶火花分級（由 SpellFx 讀取；實測校準過白晝與夜晚平衡）
@export var spark_burst_count := 72
@export var spark_width_px := 1.5
@export var spark_trail_lifetime := 0.075
@export var spark_fixed_fps := 60
@export var spark_ribbon_shape := RibbonTrailMesh.SHAPE_CROSS
@export var spark_collision_enabled := true
@export var hdr_cap := MAX_HDR

static var _cached: GraphicsProfile


## 依指定渲染方法建立對應配置（空字串時自動偵測執行期渲染器與裝置）。
static func for_method(method: String = "", force_mobile: bool = false) -> GraphicsProfile:
	var detected := method
	if detected.is_empty():
		detected = RenderingServer.get_current_rendering_method()
	if detected.is_empty():
		detected = "forward_plus"
	var p := GraphicsProfile.new()
	p.render_method = detected
	p.hdr_cap = MAX_HDR

	if detected == "gl_compatibility":
		# OpenGL Compatibility 不支援 Compute Shader 驅動的 GPUParticles3D。
		p.is_mobile = true
		p.supports_gpu_particles = false
		p.ssao_enabled = false
		p.ssil_enabled = false
		p.ssr_enabled = false
		p.volumetric_fog_enabled = false
		p.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		p.water_reflection_scale = 0.0
		p.spark_burst_count = 0
		p.spark_collision_enabled = false
		return p

	var mobile := force_mobile or detected == "mobile" or OS.has_feature("mobile")
	p.is_mobile = mobile
	p.supports_gpu_particles = true
	if mobile:
		p.ssao_enabled = false
		p.ssil_enabled = false
		p.ssr_enabled = false
		p.volumetric_fog_enabled = false
		p.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		p.water_reflection_scale = 0.35
		# 兩端維持 60Hz 確保 0.068s 短絲帶有足夠頂點段、不會斷成碎點。
		p.spark_burst_count = 52
		p.spark_width_px = 1.45
		p.spark_trail_lifetime = 0.068
		p.spark_fixed_fps = 60
		p.spark_ribbon_shape = RibbonTrailMesh.SHAPE_FLAT
		p.spark_collision_enabled = false
	else:
		p.ssao_enabled = true
		p.ssil_enabled = true
		p.ssr_enabled = true
		p.volumetric_fog_enabled = true
		p.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		p.water_reflection_scale = 0.5
		p.spark_burst_count = 72
		p.spark_width_px = 1.5
		p.spark_trail_lifetime = 0.075
		p.spark_fixed_fps = 60
		p.spark_ribbon_shape = RibbonTrailMesh.SHAPE_CROSS
		p.spark_collision_enabled = true
	return p


static func current() -> GraphicsProfile:
	if _cached == null:
		_cached = for_method()
	return _cached


static func reset() -> void:
	_cached = null


func spark_ribbon_size() -> float:
	return VOXEL_PIXEL_SIZE * spark_width_px


## 把顏色各通道安全壓在 hdr_cap（1.95）以內，保持色相比例不失真。
static func clamp_hdr(c: Color, cap: float = MAX_HDR) -> Color:
	var peak := maxf(c.r, maxf(c.g, c.b))
	if peak <= cap or peak <= 0.0001:
		return Color(maxf(c.r, 0.0), maxf(c.g, 0.0), maxf(c.b, 0.0), c.a)
	var scale := cap / peak
	return Color(maxf(c.r, 0.0) * scale, maxf(c.g, 0.0) * scale, maxf(c.b, 0.0) * scale, c.a)
