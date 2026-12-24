extends Node3D
## 像素紙片怪物。根節點的 rotation.y 是怪物朝向（自身以 +Z 為正面），這裡換成正面、背面、側面圖格。
## 紙片、俯角補償與光影和主角共用同一個 shader。圖集由 tools/gen_creatures.gd 產生。
const SHADER := preload("res://shaders/pixel_character.gdshader")
const PIXEL := 1.2 / 32.0
## ground 是圖格內腳底的 y（最後一列像素的下緣）。岩衛第 3–5 列是卸下肩甲的版本。
const SHEETS := {
	"mire_slime": {"frame": Vector2i(40, 36), "columns": 12, "rows": 3, "ground": 35, "glow": 0.5},
	"stone_golem": {"frame": Vector2i(56, 48), "columns": 12, "rows": 6, "ground": 47, "glow": 1.4},
	"frost_sentinel": {"frame": Vector2i(56, 42), "columns": 8, "rows": 3, "ground": 42, "glow": 0.9},
	"ember_sentinel": {"frame": Vector2i(56, 42), "columns": 8, "rows": 3, "ground": 42, "glow": 0.9},
}
const IDLE := 0
## 軟泥的跳躍 6 格與岩衛的走路 6 格。
const MOVE := 4
const WINDUP := 10
const LUNGE := 11
## 魔眼的蓄能 4 格。
const CHARGE := 4
const COATS := [Color.BLACK, Color.BLACK, Color("#6b4630"), Color("#8f8a7c")]
const COAT_AMOUNT := [0.0, 0.0, 0.62, 0.94]

static var _maps := {}
var sprite: Sprite3D
var _kind: String
var _sheet: Dictionary
var _mat: ShaderMaterial
var _impact := 0.0
var _stride := 0.0
var _coating := 0
var _power := 0.0
var _armored := true


static func textures(kind: String) -> Array:
	if not _maps.has(kind):
		var base := "res://assets/creatures/" + kind
		_maps[kind] = [load(base + ".png"), load(base + "_n.png"), load(base + "_m.png")]
	return _maps[kind]


func setup(kind: String) -> void:
	_kind = kind
	_sheet = SHEETS[kind]
	var maps := textures(kind)
	sprite = Sprite3D.new()
	sprite.name = "Sprite"
	sprite.texture = maps[0]
	sprite.hframes = _sheet.columns
	sprite.vframes = _sheet.rows
	sprite.pixel_size = PIXEL
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.double_sided = true
	sprite.offset = Vector2(0, _sheet.ground - _sheet.frame.y * 0.5)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("albedo_tex", maps[0])
	_mat.set_shader_parameter("normal_tex", maps[1])
	_mat.set_shader_parameter("material_tex", maps[2])
	_mat.set_shader_parameter("rim_strength", 0.92)
	_mat.set_shader_parameter("emission_strength", _sheet.glow)
	sprite.material_override = _mat
	add_child(sprite)
	pose(0.0, 0.0, 0.0, 0.0)


func apply_state(state: CombatState) -> void:
	var coating := 0
	if state.has_status("petrified"):
		coating = 3
	elif state.has_status("mud"):
		coating = 2
	elif state.is_wet_conductive() and _kind != "mire_slime":
		coating = 1
	if coating != _coating:
		_coating = coating
		_mat.set_shader_parameter("coat_color", COATS[coating])
		_mat.set_shader_parameter("coat_amount", COAT_AMOUNT[coating])
		_mat.set_shader_parameter("wet_amount", 1.0 if coating == 1 else 0.0)
	_armored = state.has_stone_armor()
	_face()


func strike() -> void:
	_impact = 1.0


func pose(t: float, delta: float, travel: float, power: float) -> void:
	_impact = maxf(_impact - delta * 3.5, 0.0)
	var moving := travel > 0.0001
	var column := IDLE + int(t * 5.0) % 4
	position.y = 0.0
	match _kind:
		"mire_slime":
			if moving:
				# 圖格與跳躍高度共用同一個相位：落地格對到地面，伸展格對到離地。
				var phase := fmod(t * 8.5, PI) / PI
				column = MOVE + mini(int(phase * 6.0), 5)
				position.y = sin(phase * PI) * 0.16
		"stone_golem":
			column = IDLE + int(t * 2.6) % 4
			if moving:
				_stride = fmod(_stride + travel * 7.4, TAU)
				column = MOVE + int(_stride / TAU * 6.0) % 6
		_:
			position.y = 0.065 + sin(t * 3.2) * 0.053
			if power > 0.02:
				column = CHARGE + mini(int(power * 4.0), 3)
			if _power != power:
				_power = power
				_mat.set_shader_parameter("emission_strength", _sheet.glow + power * power * 1.8)
	if _impact > 0.0 and _sheet.columns > LUNGE:
		# strike() 在命中當下呼叫：先播出手格，再回到後縮格收招。
		column = LUNGE if _impact > 0.45 else WINDUP
	# 出手時整張紙片往面朝方向探出，碰撞體不動。
	sprite.position.z = _impact * _impact * 0.18
	sprite.frame_coords.x = column
	_face()


## 依鏡頭與怪物朝向選正面、背面或側面那一列，並補償鏡頭俯角。
func _face() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var back := Vector3.BACK
	var right := Vector3.RIGHT
	var stretch := 1.0 / cos(deg_to_rad(33.0))
	if cam != null:
		back = cam.global_basis.z
		right = cam.global_basis.x
		stretch = 1.0 / maxf(0.2, Vector2(back.x, back.z).length())
	var facing := global_basis.z if is_inside_tree() else basis.z
	var flat := Vector2(facing.x, facing.z).normalized()
	var toward := flat.dot(Vector2(back.x, back.z).normalized())
	var side := flat.dot(Vector2(right.x, right.z).normalized())
	var row := 2
	if toward > 0.62:
		row = 0
	elif toward < -0.62:
		row = 1
	# 接近正前或正後時保留上一次的左右，避免來回翻面。
	if absf(side) > 0.12:
		sprite.flip_h = side < 0.0
	if _sheet.rows > 3 and not _armored:
		row += 3
	sprite.frame_coords.y = row
	sprite.scale = Vector3(1.0, stretch, 1.0)
	_mat.set_shader_parameter("flip_sign", -1.0 if sprite.flip_h else 1.0)
