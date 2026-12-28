extends Node
## 把執行中的遊戲換上 3D 試作模型：隱藏主角與怪物的像素紙片，掛上模型，並依遊戲狀態驅動動作。
## 只讀遊戲物件的狀態，不改玩法、碰撞與判定。由 tools/lab_3d/play.gd 與 capture_soft.gd 使用。
const Soft := preload("res://tools/lab_3d/soft_models.gd")
const Rig := preload("res://tools/lab_3d/soft_rig.gd")
const Sheet := preload("res://src/world/creature_sprite.gd")
## 模型相對像素紙片的大小，對照同鏡位截圖調整。
const SCALES := {"mage": 1.1, "mire_slime": 1.0, "stone_golem": 1.0, "frost_sentinel": 1.0, "ember_sentinel": 1.0}

var game: Node
var _mage: Rig
var _cast := 0.0
var _roll := 0.0
var _last := Vector3.ZERO


func _init(main: Node) -> void:
	game = main
	name = "Lab3D"
	# 排在遊戲節點之後，讀到的是這一幀更新完的狀態。
	process_priority = 100


func _process(delta: float) -> void:
	if not is_instance_valid(game):
		return
	var hero: Player = game.get("player")
	if hero != null and hero.sprite != null and hero.weapon != null:
		_sync_hero(hero, delta)
	var runtime: Node = game.get("spell_runtime")
	if runtime != null:
		for mob: ElementalEnemy in runtime.enemies:
			if is_instance_valid(mob) and mob._body != null and mob._body.sprite != null:
				_sync_mob(mob, delta)


func _hide(layer: GeometryInstance3D) -> void:
	layer.layers = 0
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _on_cast() -> void:
	_cast = 1.0


func _sync_hero(hero: Player, delta: float) -> void:
	if not is_instance_valid(_mage) or _mage.get_parent() != hero:
		for layer: GeometryInstance3D in [hero.sprite, hero.hand_sprite, hero.weapon.sprite]:
			_hide(layer)
		_mage = Soft.build("mage")
		_mage.scale = Vector3.ONE * SCALES.mage
		# 和像素主角同一個圖層，才吃得到只照角色的補光。杖頭的光只照主角，地面仍由遊戲原本的杖光照亮。
		for part in _mage.parts:
			part.layers = 2
		_mage.lamp.light_cull_mask = 2
		hero.add_child(_mage)
		_mage.rotation.y = atan2(hero.aim_dir.x, hero.aim_dir.z)
		_last = hero.global_position
		if not hero.has_meta("lab3d"):
			hero.set_meta("lab3d", true)
			hero.cast.connect(_on_cast.unbind(3))
			hero.spell_cast.connect(_on_cast.unbind(3))
	var step := hero.global_position - _last
	_last = hero.global_position
	step.y = 0.0
	var aim := hero.aim_dir
	if aim.length_squared() > 0.001:
		_mage.rotation.y = lerp_angle(_mage.rotation.y, atan2(aim.x, aim.z), 1.0 - exp(-delta * 16.0))
	_cast = maxf(_cast - delta * 2.8, 0.0)
	_roll = minf(_roll + delta / 0.42, 1.0) if hero.physical.action == Player.Action.ROLL else 0.0
	_mage.animate(delta, {
		"speed": step.length() / maxf(delta, 0.0001),
		"cast": _cast,
		"charge": hero.charge_progress,
		"roll": _roll,
		"downed": hero.combat_state.health <= 0.0,
	})
	_mage.set_coat(1 if hero.combat_state.is_wet_conductive() else 0)


func _sync_mob(mob: ElementalEnemy, delta: float) -> void:
	var body: Sheet = mob._body
	var rig: Rig = body.get_meta("lab3d") if body.has_meta("lab3d") else null
	if rig == null:
		_hide(body.sprite)
		rig = Soft.build(mob.kind)
		rig.scale = Vector3.ONE * SCALES[mob.kind]
		# 掛在紙片的節點底下：朝向、跳躍高度、麻痺抖動與墜落翻滾都直接沿用。
		body.add_child(rig)
		body.set_meta("lab3d", rig)
	var column: int = body.sprite.frame_coords.x
	var moving := mob.kind in ["mire_slime", "stone_golem"] and column >= Sheet.MOVE and column < Sheet.WINDUP
	rig.animate(delta, {
		"frozen": mob.combat_state.is_immobilized() or not mob.active(),
		"moving": moving,
		"hop": sin(fmod(mob._time * 8.5, PI)) if moving else 0.0,
		"stride": body._stride,
		"impact": body._impact,
		"power": body._power,
		"armored": body._armored,
	})
	rig.set_coat(body._coating)
