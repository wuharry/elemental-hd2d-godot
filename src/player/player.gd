class_name Player
extends CharacterBody3D
## 玩家：2 頭身像素角色（BLUEPRINT A9）+ 移動 + 元素佇列。
## 移動方向由外部塞進 move_input（HUD 搖桿或鍵盤），這裡不直接讀觸控。

signal cast(elements: Array[int], origin: Vector3, direction: Vector3)
signal spell_cast(spell: Dictionary, origin: Vector3, direction: Vector3)
signal loadout_changed
signal cast_denied(reason: String)
signal notice(text: String)
signal casting_changed
signal shield_raised(element: int)
signal style_changed
signal physical_impact
## 倒地結束、生命回滿後發出。由場上的 SpellRuntime 送回本區入口並重置遭遇。
signal revived

const Action := PhysicalCombat.Action
const BLADE := preload("res://assets/weapons/amber_blade.res")

const SPEED := 5.2
const AIM_INNER_RATIO := 0.55
const CHARGE_SECONDS := 1.0
const MUZZLE_OFFSET := 0.5
const DOWNED_SECONDS := 2.0
const CharacterAnimation := preload("res://src/player/character_animation.gd")
const PaperDoll := preload("res://src/player/paper_doll.gd")
const WARDROBE: PaperDoll = preload("res://assets/characters/wardrobe.res")
const WeaponAppearance := preload("res://src/player/weapon_visual.gd")
const HeldWeapon := preload("res://src/player/held_weapon.gd")
const DEFAULT_WEAPON := preload("res://assets/weapons/amber_staff.tres")
const CHAR_SHADER := preload("res://shaders/pixel_character.gdshader")
const OUTLINE_SHADER := preload("res://shaders/character_occluded.gdshader")
# B 版在世界中的顯示倍率。圖集與杖光共用同一個像素到公尺的換算。
const VISUAL_SCALE := 1.2
const PIXEL := VISUAL_SCALE / 32.0
# 紙片立在地面，垂直拉長 1/cos(pitch) 抵消俯角投影，保持原生像素的水平寬度。
const DEFAULT_CAMERA_PITCH_DEG := 33.0
const FRAME_SIZE := CharacterAnimation.FRAME_SIZE
# 正面待機格的原生像素座標，以左上角為原點。
const FEET := CharacterAnimation.FEET
const GRIP := CharacterAnimation.GRIP
const LAYER_DEPTH := 0.002
const BODY_OFFSET_X := FEET.x - FRAME_SIZE.x * 0.5
const ATLAS_COLUMNS := CharacterAnimation.COLUMNS
const ATLAS_ROWS := CharacterAnimation.ROWS
const Facing := CharacterAnimation.Facing

@export_range(1.0, 30.0, 0.5) var walk_fps := 12.0
@export_range(1.0, 6.0, 0.1) var idle_period := 3.2

var queue := ElementQueue.new()
var loadout := Elements.LOADOUT.duplicate()
var knowledge := SpellKnowledge.new()
var routes := WorldRoutes.new()
var combat_state := CombatState.new()
var physical := PhysicalCombat.new()
var kit := FieldKit.new()
var physical_enabled := false
var job_locked := false
var physical_step_allowed: Callable
var _orbit: Node3D
var _previous_weapon: WeaponAppearance
var armed_shortcut := -1
var spell_rejection: Callable
var charge_progress := 0.0
var _charge_id := ""
var _keyboard_charge := false
var shield_hold_seconds := 1.5:
	set(value):
		shield_hold_seconds = clampf(value, 1.0, 3.0) if is_finite(value) else 1.5
var _element_holds: Dictionary = {}
var training_mode := false
var _revive_time := 0.0
## 搖桿輸入，x 右、y 下（螢幕方向），長度 0..1。
var move_input := Vector2.ZERO
## 右搖桿的螢幕方向；非零時瞄準優先於移動面向。
var aim_input := Vector2.ZERO
## 截圖驗收時可關閉鍵盤輸入，避免背景按鍵影響畫面方向。
var accept_keyboard := true
## 鏡頭水平朝向（弧度），由 main 每幀更新。
var camera_yaw := 0.0
## 目前面向／瞄準的世界方向（水平）。
var aim_dir := Vector3(0, 0, 1)
## 鏡頭俯角（度），由 main 依 CameraRig.pitch_deg 設定。
var camera_pitch_deg := DEFAULT_CAMERA_PITCH_DEG:
	set(value):
		var safe_pitch := clampf(value, -80.0, 80.0) if is_finite(value) else DEFAULT_CAMERA_PITCH_DEG
		if is_equal_approx(camera_pitch_deg, safe_pitch):
			return
		camera_pitch_deg = safe_pitch
		_apply_pitch_compensation()

var _outfit := PaperDoll.DEFAULT.duplicate()
var outfit: Dictionary:
	get:
		return _outfit.duplicate()

var sprite: Sprite3D
var hand_sprite: Sprite3D
var weapon: HeldWeapon
var equipped_weapon: WeaponAppearance = DEFAULT_WEAPON
var _body_mat: ShaderMaterial
## 身體被場景擋住時的像素輪廓，接在身體材質後面畫，跟著同一格動作與換裝。
var _outline_mat: ShaderMaterial
var _standing: Array[Texture2D]
var _rolling: Array[Texture2D]
var _showing_roll := false
var _hand_mat: ShaderMaterial
## 舊測試與場景讀取用；光源的生命週期與設定由武器管理。
var staff_light: OmniLight3D:
	get:
		return weapon.emitter if weapon != null else null
var _t := 0.0
var _animation_time := 0.0
var _was_moving := false
var _face_left := false
var _stretch := 1.0


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.3
	shape.shape = capsule
	shape.position.y = 0.65
	add_child(shape)

	sprite = _new_layer()
	_body_mat = sprite.material_override
	_outline_mat = ShaderMaterial.new()
	_outline_mat.shader = OUTLINE_SHADER
	_body_mat.next_pass = _outline_mat
	weapon = HeldWeapon.new()
	add_child(weapon)
	weapon.equip(equipped_weapon)
	hand_sprite = _new_layer()
	hand_sprite.name = "GrippingHand"
	hand_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hand_mat = hand_sprite.material_override
	if not equip_outfit(_outfit):
		equip_outfit(PaperDoll.DEFAULT)
	_apply_pitch_compensation()

	# 只照角色的柔和補光（第 2 層）：降到 0.16，讓 3D 法線受光與輪廓光不被平面洗白。
	var fill := OmniLight3D.new()
	fill.light_color = Color("#fff1e0")
	fill.light_energy = 0.16
	fill.light_cull_mask = 2
	fill.omni_range = 4.0
	fill.omni_attenuation = 0.6
	fill.light_specular = 0.0
	fill.position = Vector3(0.6, 1.6, 2.0)
	add_child(fill)
	_orbit = preload("res://src/player/element_orbit.gd").new(queue)
	_orbit.scale = Vector3.ONE * VISUAL_SCALE
	_orbit.visible = not physical_enabled
	add_child(_orbit)
	_refresh_sprite()


func _new_layer() -> Sprite3D:
	var layer := Sprite3D.new()
	layer.hframes = ATLAS_COLUMNS
	layer.vframes = ATLAS_ROWS
	layer.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	layer.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	layer.shaded = true
	layer.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	layer.double_sided = true
	layer.layers = 2
	layer.offset = Vector2(-BODY_OFFSET_X, FEET.y - FRAME_SIZE.y * 0.5)
	var mat := ShaderMaterial.new()
	mat.shader = CHAR_SHADER
	mat.set_shader_parameter("rim_strength", 0.92)
	mat.set_shader_parameter("emission_strength", 0.0)
	layer.material_override = mat
	add_child(layer)
	return layer


func _dress(layer: Sprite3D, maps: Array[Texture2D]) -> void:
	layer.texture = maps[0]
	var mat := layer.material_override as ShaderMaterial
	mat.set_shader_parameter("albedo_tex", maps[0])
	mat.set_shader_parameter("normal_tex", maps[1])
	mat.set_shader_parameter("material_tex", maps[2])


## 先準備完整圖層。失敗保留上次造型，不更動角色數值與動畫進度。
func equip_outfit(selection: Dictionary) -> bool:
	var look := PaperDoll.normalize(selection)
	var maps := WARDROBE.textures(look)
	if maps.is_empty():
		return false
	_outfit = look
	if sprite != null:
		_standing = maps.body
		if physical_enabled:
			_rolling = WARDROBE.roll_textures(look)
		else:
			_rolling.clear()
		_dress(hand_sprite, maps.hand)
		_show_roll(physical.action == Action.ROLL)
	return true


func _show_roll(active: bool) -> void:
	active = active and not _rolling.is_empty()
	_showing_roll = active
	weapon.visible = not active
	hand_sprite.visible = not active
	sprite.frame = 0
	sprite.hframes = CharacterAnimation.ROLL_ANGLES.size() if active else ATLAS_COLUMNS
	sprite.vframes = 1 if active else ATLAS_ROWS
	sprite.offset.x = 0 if active else -BODY_OFFSET_X
	var maps := _rolling if active else _standing
	_dress(sprite, maps)
	_outline_mat.set_shader_parameter("albedo_tex", maps[0])
	_outline_mat.set_shader_parameter("frames", Vector2(sprite.hframes, sprite.vframes))


## 乘捷徑時身體本來就要沉進地板或門後，那段過場不描邊。
func set_outline(shown: bool) -> void:
	_body_mat.next_pass = _outline_mat if shown else null


## 僅在讀取存檔、或首次選職業成功寫入後鎖定。舊檔仍可選一次。
func restore_job(physical_job: bool, confirmed: bool) -> void:
	job_locked = false
	set_physical_enabled(physical_job)
	job_locked = confirmed


## DEV 和截圖用。正式存檔已確認的職業不能切換。
func set_physical_enabled(enabled: bool) -> void:
	if job_locked or physical_enabled == enabled:
		return
	physical_enabled = enabled
	cancel_physical()
	cancel_element_holds()
	cancel_cast_selection()
	if _orbit != null:
		_orbit.visible = not enabled
	if enabled:
		if sprite != null:
			_rolling = WARDROBE.roll_textures(_outfit)
		_previous_weapon = equipped_weapon
	equip_weapon(BLADE if enabled else _previous_weapon)
	style_changed.emit()


func cancel_physical() -> void:
	physical.cancel()
	kit.cancel()
	if _showing_roll:
		_refresh_sprite()


func can_use_kit() -> bool:
	return physical_enabled and combat_state.health > 0.0 and not combat_state.is_immobilized() and physical.action == PhysicalCombat.IDLE


func toggle_sneak() -> void:
	if can_use_kit():
		physical.toggle_sneak()


func begin_item(item: int, source: String) -> bool:
	if not can_use_kit():
		return false
	if item not in kit.owned:
		notice.emit("村井下方，過橋找銅齒輪下的暗門")
		return false
	if kit.stock[item] == 0:
		notice.emit("%s已用完，回村補充" % FieldKit.NAMES[item])
		return false
	return kit.begin(item, source)


func request_physical(action: int, confirmation := 0) -> bool:
	if not physical_enabled and (action != Action.HEAVY or has_prepared_spell() or confirmation != 0):
		return false
	if combat_state.health <= 0.0:
		return false
	if combat_state.is_immobilized():
		if combat_state.has_status("petrified"):
			combat_state.struggle_petrify()
		return false
	var input := _movement_input()
	var forward := aim_dir
	if input.length() > 0.15:
		forward = Vector3(input.x, 0, input.y).rotated(Vector3.UP, camera_yaw)
	if not physical.begin(action, forward, confirmation):
		return false
	kit.cancel()
	return true


func replace_element(slot: int, element: int) -> void:
	if physical_enabled or slot < 0 or slot >= loadout.size() or not Elements.SELECTABLE.has(element) or loadout.has(element):
		return
	cancel_element_holds()
	loadout[slot] = element
	loadout_changed.emit()


func _movement_input() -> Vector2:
	if accept_keyboard:
		var kb := Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
		if kb != Vector2.ZERO:
			return kb.normalized()
	return move_input


func _physics_process(delta: float) -> void:
	_t += delta
	knowledge.tick_cooldowns(delta)
	combat_state.tick(delta)
	if combat_state.health <= 0.0:
		_reset_charge()
		cancel_physical()
		cancel_element_holds()
		velocity = Vector3.ZERO
		if _revive_time == 0.0:
			notice.emit("力竭倒下")
		_revive_time += delta
		if _revive_time >= DOWNED_SECONDS:
			combat_state.reset()
			_revive_time = 0.0
			revived.emit()
		return
	_revive_time = 0.0
	_tick_element_holds(delta)
	_tick_charge(delta)
	var input := _movement_input()
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, camera_yaw)
	var move_speed := SPEED
	if combat_state.is_immobilized():
		cancel_physical()
		move_speed = 0.0
	else:
		if combat_state.shield_element == Elements.Type.EARTH and combat_state.shield_remaining > 0.0 and combat_state.shield_hp > 0.0:
			move_speed *= 0.5
		if combat_state.has_status("slow") or combat_state.has_status("mud"):
			move_speed *= 0.5
	if physical.sneaking:
		move_speed *= PhysicalCombat.SNEAK_SPEED
	var attacking := physical.action != PhysicalCombat.IDLE
	if attacking:
		aim_dir = physical.direction
		if physical.action in [Action.RUSH, Action.ROLL]:
			dir = physical.direction
			move_speed = physical.travel(delta) / delta
		else:
			move_speed *= 0.35 if physical.action == Action.ATTACK else 0.12
	velocity.x = dir.x * move_speed
	velocity.z = dir.z * move_speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 20.0 * delta
	if attacking and physical.action in [Action.RUSH, Action.ROLL]:
		var step := dir * move_speed * delta
		velocity.y = 0.0
		if not physical_step_allowed.is_valid() or physical_step_allowed.call(global_position + step):
			move_and_collide(step)
	else:
		move_and_slide()

	if physical.advance(delta):
		physical_impact.emit()
	if attacking:
		aim_dir = physical.direction
	elif aim_input.length() > 0.2:
		aim_dir = Vector3(aim_input.x, 0, aim_input.y).rotated(Vector3.UP, camera_yaw).normalized()
	elif input.length() > 0.1:
		aim_dir = dir.normalized()
	# 用實際位移決定踏步，推著牆時不會繼續原地走。
	var actual := get_position_delta()
	var horizontal_speed := Vector2(actual.x, actual.z).length() / maxf(delta, 0.0001)
	_update_animation(delta, horizontal_speed)


## 分區過場暫停物理，依演出實際走過的距離更新腳步，垂直乘梯時站定。
func travel_step(next: Vector3) -> void:
	var step := next - position
	position = next
	step.y = 0.0
	if step.length_squared() > 0.00001:
		aim_dir = step.normalized()
		_update_animation(step.length() / SPEED, SPEED)
	else:
		_update_animation(0, 0)


func _update_animation(delta: float, horizontal_speed: float) -> void:
	var moving := horizontal_speed > 0.1
	if moving != _was_moving:
		_animation_time = 0.0
		_was_moving = moving
	_animation_time += delta * (horizontal_speed / SPEED if moving else 1.0)
	_refresh_sprite()


func _refresh_sprite() -> void:
	var screen_dir := aim_dir.rotated(Vector3.UP, -camera_yaw)
	screen_dir.y = 0.0
	screen_dir = screen_dir.normalized()
	var facing := Facing.FRONT
	if absf(screen_dir.x) > absf(screen_dir.z):
		facing = Facing.SIDE
	elif screen_dir.z < 0.0:
		facing = Facing.BACK
	# 3/4 構圖：往畫面左方就整體鏡像，接近垂直時沿用上一次的左右，避免來回閃。
	if absf(screen_dir.x) > 0.12:
		_face_left = screen_dir.x < 0.0
	# 背面圖格本身已鏡像（右手杖轉身後在畫面右邊），所以三個面向用同一條規則。
	sprite.flip_h = _face_left
	var rolling := physical.action == Action.ROLL and not _rolling.is_empty()
	if rolling != _showing_roll:
		_show_roll(rolling)
	if rolling:
		sprite.frame = CharacterAnimation.combat_column(physical)
		_body_mat.set_shader_parameter("flip_sign", -1.0 if sprite.flip_h else 1.0)
		return
	var mirrored := sprite.flip_h != (facing == Facing.BACK)
	sprite.offset.x = BODY_OFFSET_X if mirrored else -BODY_OFFSET_X
	var column := CharacterAnimation.frame_at(_animation_time, _was_moving, walk_fps, idle_period)
	if physical.action != PhysicalCombat.IDLE:
		column = CharacterAnimation.combat_column(physical)
	sprite.frame_coords = Vector2i(column, facing)
	var pose := CharacterAnimation.pose(facing, column)
	hand_sprite.flip_h = sprite.flip_h
	hand_sprite.frame_coords = sprite.frame_coords
	hand_sprite.offset = sprite.offset
	# 沿鏡頭視線分開深度，避免同平面 z-fighting，也不把手掌往畫面上下推。
	var pitch := deg_to_rad(camera_pitch_deg)
	var camera_ray := Vector3(0.0, sin(pitch), cos(pitch)).rotated(Vector3.UP, camera_yaw)
	hand_sprite.position = camera_ray * LAYER_DEPTH * 2.0
	var flip_sign := -1.0 if sprite.flip_h else 1.0
	var bounce_dir := 0.82 if mirrored else -0.82
	var bounce_energy := 0.0
	var bounce_col := Color("#ffb969")
	if equipped_weapon != null and equipped_weapon.light_energy > 0.0:
		var pulse := maxf(0.0, equipped_weapon.light_energy + sin(_t * 3.0) * equipped_weapon.light_pulse)
		bounce_energy = clampf(pulse * 0.18, 0.0, 0.24)
		bounce_col = equipped_weapon.light_color
	var wet := 1.0 if combat_state.is_wet_conductive() else 0.0
	for mat: ShaderMaterial in [_body_mat, _hand_mat]:
		if mat != null:
			mat.set_shader_parameter("flip_sign", flip_sign)
			mat.set_shader_parameter("bounce_dir_x", bounce_dir)
			mat.set_shader_parameter("bounce_energy", bounce_energy)
			mat.set_shader_parameter("bounce_color", bounce_col)
			mat.set_shader_parameter("wet_amount", wet)
	weapon.pose(pose, mirrored, PIXEL, _stretch, camera_yaw, camera_ray * LAYER_DEPTH, _t)
	# 重擊中斷時也要把法杖轉回握點。
	weapon.swing(-1.28 if physical.sneaking else CharacterAnimation.blade_angle(physical), mirrored, pose)


func _apply_pitch_compensation() -> void:
	if sprite == null:
		return
	var c := cos(deg_to_rad(camera_pitch_deg))
	_stretch = 1.0 / c
	sprite.pixel_size = PIXEL
	sprite.scale = Vector3(1.0, _stretch, 1.0)
	if hand_sprite != null:
		hand_sprite.pixel_size = PIXEL
		hand_sprite.scale = sprite.scale
	if weapon != null and hand_sprite != null:
		_refresh_sprite()


## 換上另一支法杖或魔導書外觀；null 卸下武器，保留角色與手部動畫。
func equip_weapon(appearance: WeaponAppearance) -> void:
	equipped_weapon = appearance
	if weapon != null:
		weapon.equip(appearance)
		_refresh_sprite()


func prepared_spell() -> Dictionary:
	if armed_shortcut >= 0:
		return knowledge.shortcut_spell(armed_shortcut)
	return knowledge.manual_spell(queue.slots)


func _reset_charge() -> void:
	charge_progress = 0.0
	_charge_id = ""
	_keyboard_charge = false


func _tick_charge(delta: float) -> void:
	if not _keyboard_charge and aim_input.length() < AIM_INNER_RATIO:
		_reset_charge()
		return
	var spell := prepared_spell()
	if not SpellRules.chargeable(spell) or (_charge_id != "" and _charge_id != spell.id):
		_reset_charge()
		return
	_charge_id = spell.id
	charge_progress = minf(1.0, charge_progress + delta / CHARGE_SECONDS)


func mage_key(pressed: bool) -> void:
	if pressed:
		var spell := prepared_spell()
		if SpellRules.chargeable(spell):
			_charge_id = spell.id
			_keyboard_charge = true
		else:
			mage_primary()
	elif _keyboard_charge:
		if prepared_spell().get("id") == _charge_id:
			cast_queue(aim_dir)
		_reset_charge()


## 法師空手動佇列且未選快捷時，以既有重擊代替施法。
func mage_primary() -> void:
	if physical_enabled:
		return
	if has_prepared_spell():
		cast_queue(aim_dir)
	else:
		request_physical(Action.HEAVY)


## 把目前佇列放出去（清空佇列）。direction 是水平世界方向。
func cast_queue(direction: Vector3) -> void:
	if physical_enabled or physical.action != PhysicalCombat.IDLE or combat_state.health <= 0.0:
		return
	var spell := prepared_spell()
	var flat := Vector3(direction.x, 0, direction.z)
	if spell.is_empty() or not flat.is_finite() or flat.is_zero_approx():
		return
	if spell_rejection.is_valid():
		var reason: String = spell_rejection.call(spell, flat.normalized())
		if not reason.is_empty():
			cancel_cast_selection()
			cast_denied.emit(reason)
			return
	if _charge_id == spell.id and charge_progress > 0.0:
		# 只增加石塊份額，冰雹的冰傷與冰凍累積量不隨蓄力變化。
		var earth_ratio: float = float(spell.elements.count(Elements.Type.EARTH)) / spell.elements.size()
		spell["stone_bonus"] = spell.damage * charge_progress * earth_ratio
		spell.damage += spell.stone_bonus
	_reset_charge()
	aim_dir = flat.normalized()
	_refresh_sprite()
	if armed_shortcut < 0:
		queue.clear()
	elif knowledge.cooldown_left(spell.id) > 0.0:
		cancel_cast_selection()
		return
	else:
		knowledge.start_cooldown(spell)
	armed_shortcut = -1
	casting_changed.emit()
	var origin := global_position + Vector3(0, 0.9, 0) + aim_dir * MUZZLE_OFFSET
	cast.emit(spell["elements"], origin, aim_dir)
	spell_cast.emit(spell, origin, aim_dir)


func arm_shortcut(slot: int) -> bool:
	if physical_enabled:
		return false
	var spell := knowledge.shortcut_spell(slot)
	if spell.is_empty():
		return false
	if knowledge.cooldown_left(spell.id) > 0.0:
		return false
	_reset_charge()
	armed_shortcut = -1 if armed_shortcut == slot else slot
	casting_changed.emit()
	return true


func cancel_cast_selection() -> void:
	_reset_charge()
	armed_shortcut = -1
	casting_changed.emit()


func has_prepared_spell() -> bool:
	return not physical_enabled and (not queue.is_empty() or armed_shortcut >= 0)


## 觸控與鍵盤共用長按計時；成功開盾的那次放開不能再加入元素。
func begin_element_hold(source: String, slot: int) -> bool:
	if physical_enabled or combat_state.health <= 0.0 or slot < 0 or slot >= loadout.size() or _element_holds.has(source):
		return false
	if combat_state.has_status("petrified"):
		combat_state.struggle_petrify()
	for hold: Dictionary in _element_holds.values():
		if hold["slot"] == slot:
			return false
	_element_holds[source] = {"slot": slot, "element": loadout[slot], "elapsed": 0.0, "triggered": false}
	return true


func finish_element_hold(source: String, cancelled: bool = false) -> void:
	if not _element_holds.has(source):
		return
	var hold: Dictionary = _element_holds[source]
	_element_holds.erase(source)
	if cancelled or hold["triggered"] or loadout[hold["slot"]] != hold["element"]:
		return
	queue.add(hold["element"])


func cancel_element_holds() -> void:
	_element_holds.clear()


func hold_progress(slot: int) -> float:
	for hold: Dictionary in _element_holds.values():
		if hold["slot"] == slot:
			return minf(float(hold["elapsed"]) / shield_hold_seconds, 1.0)
	return 0.0


func _tick_element_holds(delta: float) -> void:
	for hold: Dictionary in _element_holds.values():
		hold["elapsed"] += delta
		if not hold["triggered"] and hold["elapsed"] >= shield_hold_seconds:
			hold["triggered"] = true
			if combat_state.activate_shield(hold["element"]):
				shield_raised.emit(hold["element"])


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset_charge()
		cancel_element_holds()
		move_input = Vector2.ZERO
		aim_input = Vector2.ZERO
