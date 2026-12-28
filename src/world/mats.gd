class_name Mats
extends RefCounted
## 材質唯一出口（BLUEPRINT A1、A2、A6）。場景裡不要自己 new 材質，一律從這裡拿。

const TEX_DIR := "res://assets/textures/"
## 64px 貼圖鋪 2 公尺 → 全場 32 px／公尺。
const TEXEL_SCALE := 0.5

## 預先組裝的場景有自己的窗戶和燈罩，不能讓當前時段改到下一區的材質。
class Palette:
	var cache: Dictionary = {}
	var windows: Array[StandardMaterial3D] = []
	var lamps: Array[StandardMaterial3D] = []


static var active := Palette.new()
static var _cache: Dictionary:
	get: return active.cache
static var window_mats: Array[StandardMaterial3D]:
	get: return active.windows
static var glow_mats: Array[StandardMaterial3D]:
	get: return active.lamps


static func reset() -> void:
	active = Palette.new()


static func tex(name: String) -> Texture2D:
	return load(TEX_DIR + name + ".png") as Texture2D


## 有法線圖就用，沒有就給一張「完全平」的 1px 法線圖。
static func normal_or_flat(name: String) -> Texture2D:
	if ResourceLoader.exists(TEX_DIR + name + "_n.png"):
		return tex(name + "_n")
	if not _cache.has("flat_normal"):
		var img := Image.create(1, 1, false, Image.FORMAT_RGB8)
		img.set_pixel(0, 0, Color(0.5, 0.5, 1.0))
		_cache["flat_normal"] = ImageTexture.create_from_image(img)
	return _cache["flat_normal"]


static func route_roof() -> ShaderMaterial:
	if not _cache.has("route_roof"):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/route_roof.gdshader")
		_cache.route_roof = mat
	return _cache.route_roof


## 金屬零件（齒輪、火盆）：同一套 triplanar 像素貼圖，只是帶金屬反光。
static func metal(tint: Color) -> StandardMaterial3D:
	var key := "metal:%s" % tint.to_html()
	if _cache.has(key):
		return _cache[key]
	# 金屬度不能太高：地下城的天空是黑的，高金屬度只會反射一片黑，銅色就不見了
	var m: StandardMaterial3D = tri("stone_wall", tint, 0.5, 0.8).duplicate()
	m.metallic = 0.35
	_cache[key] = m
	return m


## 方塊用的 triplanar 材質：貼圖依 local 座標鋪，方塊多大像素都一樣大。
static func tri(name: String, tint: Color = Color.WHITE, roughness: float = 0.95, normal_scale: float = 1.0) -> StandardMaterial3D:
	var key := "tri:%s:%s:%.2f:%.2f" % [name, tint.to_html(), roughness, normal_scale]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(name)
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * TEXEL_SCALE
	m.uv1_triplanar_sharpness = 60.0
	m.roughness = roughness
	m.set_meta("batch_kind", "triplanar")
	if ResourceLoader.exists(TEX_DIR + name + "_n.png"):
		m.normal_enabled = true
		m.normal_texture = tex(name + "_n")
		m.normal_scale = normal_scale
	_cache[key] = m
	return m


static func flat(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var key := "flat:%s:%.2f" % [color.to_html(), roughness]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	_cache[key] = m
	return m


## 剖面屋外的暗底，避免日照、窗影與霧落在屋外的虛空。
static func cutaway_backdrop() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.albedo_color = Color("#090919")
	return m


## 一般 UV 的貼圖面片（門、翅膀、落葉）。
static func quad(name: String, tint: Color = Color.WHITE, cutout: bool = false, two_sided: bool = false) -> StandardMaterial3D:
	var key := "quad:%s:%s:%s:%s" % [name, tint.to_html(), cutout, two_sided]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(name)
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.9
	if cutout:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
	if two_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache[key] = m
	return m


## 窗戶：variant 0 傍晚就亮、1 入夜才亮、2 幾乎不亮。
static func window(variant: int) -> StandardMaterial3D:
	if window_mats.is_empty():
		for i in 3:
			var m := StandardMaterial3D.new()
			m.albedo_texture = tex("window")
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			m.roughness = 0.35
			m.emission_enabled = true
			m.emission_texture = tex("window_e")
			m.emission = Color("#ffa040")
			m.emission_energy_multiplier = 0.0
			window_mats.append(m)
	return window_mats[variant % 3]


## 人造光源的發光體（燈罩）。強度由 TimeOfDay 控制。
static func lamp_glow() -> StandardMaterial3D:
	if glow_mats.is_empty():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#f3d9a0")
		m.emission_enabled = true
		m.emission = Color("#ffb45e")
		m.emission_energy_multiplier = 0.0
		glow_mats.append(m)
	return glow_mats[0]


## 永遠發光的純色（火焰、螢火蟲、水晶）。
static func emissive(color: Color, energy: float) -> StandardMaterial3D:
	var key := "emi:%s:%.2f" % [color.to_html(), energy]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	_cache[key] = m
	return m


static func waygate_veil() -> ShaderMaterial:
	const KEY := "waygate_veil"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/waygate_veil.gdshader")
		_cache[KEY] = mat
	return _cache[KEY]


## 祭壇的程序化像素面，時間使用 instance uniform，材質可共用。
static func altar_surface(kind: String) -> ShaderMaterial:
	assert(kind in ["flame", "water", "frost", "arcane_orb", "life"])
	var key := "altar_surface:" + kind
	if not _cache.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/altar_%s.gdshader" % kind)
		if kind == "arcane_orb":
			mat.set_shader_parameter("violet_color", Elements.color(Elements.Type.ARCANE))
			mat.set_shader_parameter("ruby_color", Elements.gradient_color(Elements.Type.ARCANE, 1.0))
		_cache[key] = mat
	return _cache[key]


## 霧場使用固定數量的像素面片；軟邊在 shader 量化，不放巨大不透明方塊。
static func spell_mist() -> ShaderMaterial:
	const KEY := "spell_mist"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/spell_mist.gdshader")
		_cache[KEY] = mat
	return _cache[KEY]


static func shield_circle() -> ShaderMaterial:
	const KEY := "shield_circle"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/shield_circle.gdshader")
		_cache[KEY] = mat
	return _cache[KEY]


static func shield_aura() -> ShaderMaterial:
	const KEY := "shield_aura"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/shield_aura.gdshader")
		_cache[KEY] = mat
	return _cache[KEY]


static func spell_zone_pool() -> ShaderMaterial:
	const KEY := "spell_zone_pool"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/spell_zone_pool.gdshader")
		_cache[KEY] = mat
	return _cache[KEY]


static func spell_orb() -> ShaderMaterial:
	const KEY := "spell_orb"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/spell_orb.gdshader")
		_cache[KEY] = mat
	return _cache[KEY]


## 法術粒子共用一份材質；ground 版把面片攤平在地上當貼花。
static func fx_particle(ground: bool) -> ShaderMaterial:
	var key := "fx_particle:%s" % ground
	if not _cache.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/fx_particle.gdshader")
		mat.set_shader_parameter("ground", ground)
		mat.set_shader_parameter("flipbook", preload("res://assets/fx/flipbooks.png"))
		_cache[key] = mat
	return _cache[key]


static func fx_distort() -> ShaderMaterial:
	const KEY := "fx_distort"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/fx_distort.gdshader")
		_cache[KEY] = mat
	return _cache[KEY]


static func fx_beam() -> ShaderMaterial:
	const KEY := "fx_beam"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/fx_beam.gdshader")
		_cache[KEY] = mat
	return _cache[KEY]


## 寫實柔邊層（BLUEPRINT 第 2 節法術例外）：火、煙、爆炸共用一份。contact 版會讀深度，在接觸面淡出。
static func fx_soft(contact: bool) -> ShaderMaterial:
	var key := "fx_soft:%s" % contact
	if not _cache.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/fx_soft.gdshader") if contact else preload("res://shaders/fx_soft_mobile.gdshader")
		mat.set_shader_parameter("light_atlas", preload("res://assets/fx/soft_light.png"))
		mat.set_shader_parameter("body_atlas", preload("res://assets/fx/soft_body.png"))
		mat.set_shader_parameter("water_atlas", preload("res://assets/fx/soft_water.png"))
		mat.render_priority = 2
		_cache[key] = mat
	return _cache[key]


## 連續的水柱。比粒子先畫，水花與水滴才會疊在它前面。
static func fx_liquid(contact: bool) -> ShaderMaterial:
	var key := "fx_liquid:%s" % contact
	if not _cache.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/fx_liquid.gdshader") if contact else preload("res://shaders/fx_liquid_mobile.gdshader")
		mat.render_priority = 1
		_cache[key] = mat
	return _cache[key]


## 法術的冰：冰錐、冰晶與碎冰共用。
static func fx_ice(refract: bool) -> ShaderMaterial:
	var key := "fx_ice:%s" % refract
	if not _cache.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/fx_ice.gdshader") if refract else preload("res://shaders/fx_ice_mobile.gdshader")
		mat.render_priority = 1
		_cache[key] = mat
	return _cache[key]


static func fx_rock() -> ShaderMaterial:
	const KEY := "fx_rock"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/fx_rock.gdshader")
		_cache[KEY] = mat
	return _cache[KEY]


static func fx_ribbon() -> ShaderMaterial:
	const KEY := "fx_ribbon"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/fx_ribbon.gdshader")
		mat.render_priority = 3
		_cache[KEY] = mat
	return _cache[KEY]


## 螢幕貼圖不含透明物，所以折射要比水面和火焰先畫。
static func fx_refract() -> ShaderMaterial:
	const KEY := "fx_refract"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/fx_refract.gdshader")
		mat.render_priority = -8
		_cache[KEY] = mat
	return _cache[KEY]


static func element_wisp() -> ShaderMaterial:
	const KEY := "element_wisp"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/element_wisp.gdshader")
		mat.set_shader_parameter("atlas", preload("res://assets/characters/element_wisps.png"))
		_cache[KEY] = mat
	return _cache[KEY]


static func element_orbit_core() -> ShaderMaterial:
	const KEY := "element_orbit_core"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/element_orbit_core.gdshader")
		_cache[KEY] = mat
	return _cache[KEY]


static func status_wet_puddle() -> ShaderMaterial:
	const KEY := "status_wet_puddle"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/status_wet_puddle.gdshader")
		_cache[KEY] = mat
	return _cache[KEY]


## 能量的外緣保留元素色，核心輸出 HDR；不依賴 unshaded 會忽略的 EMISSION。
static func altar_energy(color: Color, core_luminance: float) -> ShaderMaterial:
	var key := "altar_energy:%s:%.2f" % [color.to_html(), core_luminance]
	if not _cache.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/altar_energy.gdshader")
		mat.set_shader_parameter("energy_color", color)
		mat.set_shader_parameter("core_luminance", core_luminance)
		_cache[key] = mat
	return _cache[key]


static func altar_earth() -> ShaderMaterial:
	const KEY := "altar_earth"
	if not _cache.has(KEY):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/altar_earth.gdshader")
		mat.set_shader_parameter("albedo_tex", tex("stone_wall"))
		mat.set_shader_parameter("normal_tex", normal_or_flat("stone_wall"))
		mat.set_shader_parameter("rock_tint", Color("#d1af7b"))
		_cache[KEY] = mat
	return _cache[KEY]


static func altar_ice(size: Vector3) -> ShaderMaterial:
	var key := "altar_ice:%s" % size
	if not _cache.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/altar_ice.gdshader")
		mat.set_shader_parameter("crystal_size", size)
		_cache[key] = mat
	return _cache[key]


static func altar_arcane(instance_gradient: bool = true) -> ShaderMaterial:
	var key := "altar_arcane:%s" % instance_gradient
	if not _cache.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/altar_arcane.gdshader")
		mat.set_shader_parameter("instance_gradient", instance_gradient)
		mat.set_shader_parameter("violet_color", Elements.color(Elements.Type.ARCANE))
		mat.set_shader_parameter("ruby_color", Elements.gradient_color(Elements.Type.ARCANE, 1.0))
		_cache[key] = mat
	return _cache[key]


## 樹葉方塊：貼圖同 tri()，外加整塊隨風晃動。季節可換用專屬葉片貼圖。
static func foliage(tint: Color = Color.WHITE, sway: float = 0.05, tex_name: String = "leaves") -> ShaderMaterial:
	var key := "foliage:%s:%s:%.3f" % [tex_name, tint.to_html(), sway]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/foliage_block.gdshader")
	m.set_shader_parameter("albedo_tex", tex(tex_name))
	m.set_shader_parameter("normal_tex", tex("leaves_n"))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("texel_scale", TEXEL_SCALE)
	m.set_shader_parameter("sway", sway)
	m.set_meta("batch_kind", "foliage")
	m.set_meta("foliage_tex", tex_name)
	_cache[key] = m
	return m


## 合併網格保留每個原始方塊的 local triplanar 座標；色調由頂點資料帶入。
## 只轉換 tri() 建立的簡單不透明材質，其他材質保留原物件供時段系統調整。
static func batched_tri(source: StandardMaterial3D) -> ShaderMaterial:
	var normal_id := source.normal_texture.get_instance_id() if source.normal_texture else 0
	var key := "batch_tri:%d:%d:%s:%s:%.4f:%.4f:%.4f:%.4f" % [
		source.albedo_texture.get_instance_id(), normal_id, source.uv1_scale, source.uv1_offset,
		source.uv1_triplanar_sharpness, source.roughness, source.normal_scale, source.metallic]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/batched_triplanar.gdshader")
	m.set_shader_parameter("albedo_tex", source.albedo_texture)
	m.set_shader_parameter("normal_tex", source.normal_texture if source.normal_enabled else normal_or_flat("flat"))
	m.set_shader_parameter("texel_scale", source.uv1_scale)
	m.set_shader_parameter("texel_offset", source.uv1_offset)
	m.set_shader_parameter("blend_sharpness", source.uv1_triplanar_sharpness)
	m.set_shader_parameter("roughness", source.roughness)
	m.set_shader_parameter("normal_depth", source.normal_scale if source.normal_enabled else 0.0)
	m.set_shader_parameter("metallic", source.metallic)
	_cache[key] = m
	return m


## 方塊中心、搖擺幅度與色調已在頂點裡，因此共用同一葉片貼圖的樹能合批。
static func batched_foliage(tex_name: String = "leaves") -> ShaderMaterial:
	var key := "batch_foliage:" + tex_name
	if _cache.has(key):
		return _cache[key]
	var m: ShaderMaterial = foliage(Color.WHITE, 0.05, tex_name).duplicate()
	m.set_shader_parameter("batched", true)
	_cache[key] = m
	return m


static func waterfall() -> ShaderMaterial:
	if not _cache.has("waterfall"):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/waterfall.gdshader")
		_cache["waterfall"] = m
	return _cache["waterfall"]
