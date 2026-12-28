class_name SpellRuntime
extends Node3D
## 場上法術、環境物理互動與野外元素遭遇執行層（純配方／狀態在 src/combat/）。
## 世界切換時整棵子樹一起釋放，無跨場景殘留計時器。

signal feedback(message: String)
signal coins_earned(amount: int)
signal impact(strength: float)
signal noise_emitted(at: Vector3, radius: float)
signal rain_requested

var sounds := preload("res://src/world/mage_audio.gd").new()
var _next_hit_kick := 0.0

const MAX_PROJECTILES := 32
const MAX_ZONES := 8
const MAX_STRUCTURES := 8
const MAX_MINES := 15
## 待機的地雷與立著的魔晶，只有玩家附近的才冒煙、漏電、發光，畫面外的不必畫。
const IDLE_FX_NEAR := 18.0
const MAX_FLASHES := 48
const TURRET_INTERVAL := 2.2
const TURRET_RANGE := 7.0
const PROJECTILE_SPEED := 11.0
const ZONE_TICK := 0.5
const FusionStructure := preload("res://src/world/fusion_structure.gd")
## 雙圈重疊連鎖半徑（spell_table.md S4：連鎖圈與觸電圈可獨立調校；潮濕單位兩圈皆大幅放大）
const CHAIN_OUT_DRY := 0.65
const CHAIN_IN_DRY := 0.50
const CHAIN_OUT_METAL := 0.80
const CHAIN_OUT_WET := 1.30
const CHAIN_IN_WET := 1.15

var player: Player
var time_of_day: TimeOfDay
var knowledge: SpellKnowledge
var targets: Array[TrainingTarget] = []
var enemies: Array[ElementalEnemy] = []
var alerts: EncounterAlerts
var melee: PhysicalRuntime
var projectiles: Array[Dictionary] = []
var zones: Array[Dictionary] = []
var structures: Array[Dictionary] = []
var mines: Array[Dictionary] = []
var env_objects: Array[Dictionary] = []
var turret_mode := -1
var turret_shots := 0
var _def: SceneDef
var _passthrough: Array[RID] = []
var _flashes: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []
var _chill_patches: Array[Dictionary] = []
var _turret: StaticBody3D
var _turret_core: MeshInstance3D
var _turret_timer := 0.0
var _book: Node3D
var _station: Node3D
var _shield: Node3D
var _shield_circle: MeshInstance3D
var _shield_aura: MeshInstance3D
var _shield_wards: Array[MeshInstance3D] = []
var _shield_sparks: Array[MeshInstance3D] = []
var _shield_light: OmniLight3D
var _shield_element := -1
var _shield_cast_flash := 0.0
var _shield_was_active := false
var _status_timer := 0.0
var _player_ice: Node3D
## 玩家著火時和怪物共用柔邊火焰（_tick_bodies）；這個旗標給測試與其他特效判斷。
var _player_burning := false
var _player_wet_root: Node3D
var _player_wet_puddle: MeshInstance3D
var _player_wet_drips: Array[MeshInstance3D] = []
var _clock := 0.0
## 玩家進入本區的落點，第一個物理幀記下，倒地後送回這裡。
var _entry := Vector3.INF
var fx: SpellFx
var _emitters: Array[Dictionary] = []
## 著火的目標上一幀的位置，火舌才會跟著身體走。
var _body_spots := {}
var _rng := RandomNumberGenerator.new()


func setup(owner_player: Player, lighting: TimeOfDay, spells: SpellKnowledge, effects: SpellFx = null) -> void:
	_rng.seed = 0x5EED1234
	player = owner_player
	player.spell_rejection = _spell_rejection
	player.on_ice = is_on_frozen_ice.bind(0.0)
	time_of_day = lighting
	knowledge = spells
	name = "SpellRuntime"
	add_to_group("spell_runtime")
	bind_terrain(get_parent() as GameWorld)
	fx = effects if effects else SpellFx.new()
	add_child(fx)
	add_child(sounds)
	sounds.setup(player)
	for i in _def.training_targets.size():
		var target := TrainingTarget.new()
		target.name = "MetalTarget" if i == 2 else "WoodTarget%d" % (i + 1)
		target.is_metal = i == 2
		var at := _def.training_targets[i]
		target.position = Vector3(at.x, 0, at.y)
		add_child(target)
		targets.append(target)
	if _def.training_turret.is_finite():
		_build_turret()
	_setup_env_props()
	_setup_encounters()
	player.style_changed.connect(_sync_combat_style)
	player.revived.connect(_return_to_entry)
	_sync_combat_style()
	_build_shield()
	_build_player_status_fx()


## 旅店內各房只保留爐火與盆面。節點、施法效果和計時器仍隨原場景卸載。
func inn_state() -> Dictionary:
	if not _is_inn():
		return {}
	var state := {"scene": _def.id}
	for obj: Dictionary in env_objects:
		if obj.kind == "brazier" and obj.flame_root is Build.HearthGlow:
			state.lit = obj.lit
		elif obj.kind == "station" and obj.node.key == "washstand":
			state.washstand = obj.node.state
	return state


func restore_inn_state(state: Dictionary) -> void:
	if not _is_inn() or state.get("scene", "") != _def.id:
		return
	for obj: Dictionary in env_objects:
		if obj.kind == "brazier" and obj.flame_root is Build.HearthGlow:
			if state.get("lit") is bool:
				_set_brazier_lit(obj, state.lit)
		elif obj.kind == "station" and obj.node.key == "washstand":
			if state.get("washstand") in ["water", "frozen"]:
				(obj.node as ShopStation).show_state(state.washstand)


func _is_inn() -> bool:
	return _def != null and (_def.id == "tavern" or _def.id in SceneDef.GUEST_ROOMS)


## 換季後靜態碰撞體的 RID 已更新，角色和場上物件沿用原本的狀態。
func bind_terrain(world: GameWorld) -> void:
	_def = world.def
	for enemy in enemies:
		enemy.terrain = _def
	_passthrough.clear()
	_collect_passthrough(world)


func _collect_passthrough(node: Node) -> void:
	if node == self:
		return
	if node is CollisionObject3D and node.get_meta("spell_passthrough", false):
		_passthrough.append((node as CollisionObject3D).get_rid())
	for child in node.get_children():
		_collect_passthrough(child)


func _setup_env_props() -> void:
	# 構造和碰撞由場景零件提供，法術只控制火光。預載中的鄰區尚未進樹。
	for station: ShopStation in get_tree().get_nodes_in_group("shop_stations"):
		if get_parent().is_ancestor_of(station):
			var source := station.to_global(station.source)
			env_objects.append({"kind": "station", "node": station, "body": station.body,
				"pos": Vector3(source.x, 0, source.z), "radius": station.radius, "source": source})
	for glow: Build.HearthGlow in get_tree().get_nodes_in_group("interactive_hearths"):
		if get_parent().is_ancestor_of(glow):
			var source := glow.to_global(glow.source)
			env_objects.append({"kind": "brazier", "node": glow.get_parent(), "body": glow.body,
				"pos": Vector3(source.x, 0, source.z), "radius": glow.radius, "lit": true,
				"flame_root": glow, "flames": glow.flames, "source": source})
	for spec: Dictionary in _def.env_props:
		var kind := str(spec.get("kind", "puddle"))
		var pos2: Vector2 = spec.get("pos", Vector2.ZERO)
		var pos3 := Vector3(pos2.x, 0.0, pos2.y)
		var radius := float(spec.get("radius", 1.25))
		match kind:
			"puddle":
				var root := Node3D.new()
				root.name = "EnvPuddle"
				root.position = pos3
				add_child(root)
				var puddle_quad: MeshInstance3D = null
				if bool(spec.get("spawn_mesh", false)):
					puddle_quad = Build.quad(root, Vector2(radius * 2.1, radius * 1.65), Vector3(0, 0.026, 0),
						Mats.status_wet_puddle(), Vector3(-90.0, 0.0, 0.0))
					puddle_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var ice_sz := Vector3(radius * 1.62, 0.05, radius * 1.15)
				var ice_sheet := Build.box(root, ice_sz, Vector3(0, 0.028, 0), Mats.altar_ice(ice_sz))
				ice_sheet.visible = false
				env_objects.append({"kind": "puddle", "node": root, "pos": pos3, "radius": radius,
					"puddle_quad": puddle_quad, "ice_mesh": ice_sheet, "frozen_remaining": 0.0, "interacted": false})
			"brazier":
				var lit := bool(spec.get("lit", false))
				var root := Node3D.new()
				root.name = "EnvBrazier"
				root.position = pos3
				add_child(root)
				var body := StaticBody3D.new()
				root.add_child(body)
				var cshape := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(0.68, 0.92, 0.68)
				cshape.shape = box
				cshape.position.y = 0.46
				body.add_child(cshape)
				var dark_stone := Mats.tri("stone_wall", Color("#6c6678"))
				Build.box(body, Vector3(0.70, 0.22, 0.70), Vector3(0, 0.11, 0), dark_stone)
				Build.box(body, Vector3(0.42, 0.42, 0.42), Vector3(0, 0.42, 0), dark_stone)
				Build.box(body, Vector3(0.78, 0.18, 0.78), Vector3(0, 0.72, 0), Mats.metal(Color("#b68e56")))
				Build.box(body, Vector3(0.54, 0.08, 0.54), Vector3(0, 0.80, 0), Mats.flat(Color("#2a1e24")))
				# 微亮餘燼炭塊，讓未點燃火盆在白天灰石板上也能一眼辨識
				for coal_p: Vector3 in [Vector3(-0.10, 0.85, 0.04), Vector3(0.11, 0.85, -0.06), Vector3(0.0, 0.86, 0.10)]:
					Build.box(body, Vector3(0.11, 0.07, 0.11), coal_p, Mats.altar_energy(Color("#d85628"), 1.35))
				var flame_root := Node3D.new()
				root.add_child(flame_root)
				var flames: Array[MeshInstance3D] = []
				for angle: float in [20.0, 110.0]:
					var fl := Build.box(flame_root, Vector3(0.58, 0.72, 0.015625), Vector3(0, 1.08, 0),
						Mats.altar_surface("flame"), Vector3(0, angle, 0))
					fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					flames.append(fl)
				var light := OmniLight3D.new()
				light.position = Vector3(0, 1.22, 0)
				light.light_color = Color("#ff9d44")
				light.light_energy = 1.15 if lit else 0.0
				light.omni_range = 4.6
				light.omni_attenuation = 1.5
				light.shadow_enabled = false
				light.light_volumetric_fog_energy = 0.0
				light.visible = lit
				# 標記 magic_lights 以免白晝時被 TimeOfDay 關掉玩家親手點燃的火光
				light.add_to_group("magic_lights")
				flame_root.add_child(light)
				flame_root.visible = lit
				env_objects.append({"kind": "brazier", "node": root, "body": body, "pos": pos3, "radius": 0.95,
					"lit": lit, "flame_root": flame_root, "flames": flames, "light": light})
			"frost_crystal":
				var root := Node3D.new()
				root.name = "EnvFrostCrystal"
				root.position = pos3
				add_child(root)
				var body := StaticBody3D.new()
				root.add_child(body)
				var cshape := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(0.92, 1.35, 0.92)
				cshape.shape = box
				cshape.position.y = 0.68
				body.add_child(cshape)
				Build.box(body, Vector3(0.96, 0.14, 0.88), Vector3(0, 0.07, 0), Mats.tri("stone_wall", Color("#564c6e")))
				var s0 := Vector3(0.46, 1.36, 0.40)
				var s1 := Vector3(0.32, 0.92, 0.28)
				Build.prism(body, s0, Vector3(0, 0.68, 0), Mats.altar_ice(s0), Vector3(4, 18, -5))
				Build.prism(body, s1, Vector3(-0.28, 0.46, 0.12), Mats.altar_ice(s1), Vector3(12, -25, 16))
				Build.prism(body, s1, Vector3(0.28, 0.42, -0.10), Mats.altar_energy(Color("#b678ff"), 1.65), Vector3(-10, 32, -18))
				var light := OmniLight3D.new()
				light.position = Vector3(0, 0.85, 0)
				light.light_color = Color("#74d8ff")
				light.light_energy = 0.75
				light.omni_range = 3.2
				light.shadow_enabled = false
				light.light_volumetric_fog_energy = 0.0
				light.add_to_group("magic_lights")
				root.add_child(light)
				env_objects.append({"kind": "frost_crystal", "node": root, "body": body, "pos": pos3, "radius": 0.95, "active": true})
			"crate":
				var root := Node3D.new()
				root.name = "EnvCrate"
				root.position = pos3
				add_child(root)
				var crate_mesh := PropBuilder.crate(0.76)
				root.add_child(crate_mesh)
				var body := Build.collider(root, Vector3(0.78, 0.78, 0.78), Vector3(0, 0.39, 0))
				env_objects.append({"kind": "crate", "node": root, "body": body, "pos": pos3, "radius": 0.85, "active": true})
			"lava_vent":
				var root := Node3D.new()
				root.name = "EnvLavaVent"
				root.position = pos3
				add_child(root)
				var pool := Build.quad(root, Vector2(radius * 2.0, radius * 2.0), Vector3(0, 0.032, 0),
					Mats.spell_zone_pool(), Vector3(-90.0, 0.0, 0.0))
				pool.set_instance_shader_parameter("primary_color", Color("#ff5e1f"))
				pool.set_instance_shader_parameter("accent_color", Color("#ffd15c"))
				pool.set_instance_shader_parameter("style_id", 0.0)
				pool.set_instance_shader_parameter("fade_alpha", 1.0)
				pool.set_instance_shader_parameter("world_radius", radius)
				pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				env_objects.append({"kind": "lava_vent", "node": root, "pool": pool, "pos": pos3, "radius": radius, "cooled": 0.0})
			"mine_cart":
				var cart := SetPieces.mine_cart(int(absf(pos2.x * 13.0 + pos2.y * 7.0)) + 20, true)
				cart.name = "EnvMineCart"
				cart.position = Vector3(pos2.x, 0.09, pos2.y)
				cart.rotation_degrees.y = float(spec.get("yaw", 0.0))
				add_child(cart)
				var cart_body: StaticBody3D = null
				for ch in cart.get_children():
					if ch is StaticBody3D:
						cart_body = ch
				env_objects.append({"kind": "mine_cart", "node": cart, "body": cart_body, "pos": cart.position,
					"radius": 1.15, "vel": Vector3.ZERO, "slide_rem": 0.0, "hit_ids": [], "slide_ctx": {}, "interacted": false})


func _sync_combat_style() -> void:
	if melee:
		melee.free()
	melee = PhysicalRuntime.new()
	add_child(melee)
	melee.setup(self)
	if _station:
		_station.free()
		_station = null
		_book = null
	var action := "go_" + Scenes.hideout(player.physical_enabled)
	if not _def.interactions.has(action):
		return
	_station = Node3D.new()
	add_child(_station)
	var gate := preload("res://src/world/hidden_entrance.gd").new()
	_station.add_child(gate)
	gate.setup(player, _def.interactions[action])
	if not player.physical_enabled and _def.interactions.has("rain_book"):
		var lectern := TrainingProps.lectern()
		var p: Vector2 = _def.interactions.rain_book
		lectern.position = Vector3(p.x, 0, p.y - 0.65)
		_station.add_child(lectern)
		_book = lectern.get_node("Spellbook")
		refresh_book()


func _setup_encounters() -> void:
	alerts = EncounterAlerts.new()
	add_child(alerts)
	alerts.setup(enemies, player)
	alerts.mobilize.connect(_spawn_enemy)
	_fill_encounters()


func _fill_encounters() -> void:
	for spec: Dictionary in _def.encounters:
		if spec.get("social") == "squad" and spec.get("role") == "reserve" and spec.has("group_id"):
			alerts.reserves.append(spec)
		else:
			_spawn_enemy(spec)


## 倒地的代價：退回本區入口，遭遇全部重置。金幣、道具存量與捷徑不變。
func _return_to_entry() -> void:
	for collection: Array[Dictionary] in [projectiles, zones, mines, structures]:
		while not collection.is_empty():
			_remove_effect(collection, collection.size() - 1)
	_bursts.clear()
	for enemy in enemies:
		if is_instance_valid(enemy):
			remove_child(enemy)
			enemy.queue_free()
	enemies.clear()
	alerts.clear()
	_fill_encounters()
	if _entry.is_finite():
		player.position = _entry
		player.velocity = Vector3.ZERO
	feedback.emit("退回本區入口" if _def.encounters.is_empty() else "退回本區入口 · 敵人已重整")


func _spawn_enemy(spec: Dictionary, clue := Vector2.INF, event_id := 0) -> void:
	var enemy := ElementalEnemy.new()
	enemy.configure(str(spec.get("kind", "mire_slime")), spec.get("pos", Vector2.ZERO), _def, spec)
	var index := _def.encounters.find(spec)
	if index >= 0:
		enemy.bounty = "%s:%d" % [_def.id, index]
	add_child(enemy)
	enemy.defeated.connect(_on_enemy_defeated)
	enemy.bolt_fired.connect(_on_enemy_bolt_fired)
	enemy.noticed.connect(alerts.noticed)
	enemies.append(enemy)
	if clue.is_finite():
		enemy.investigate(clue, _clock, event_id)


## 一次性的遊戲事件。步行、排元素和霧不發聲，牆隔音，霧不隔音。
func emit_noise(at: Vector3, kind: String) -> void:
	var radius: float = EnemyAwareness.HEARING.get(kind, 0.0)
	if radius <= 0.0:
		return
	noise_emitted.emit(at, radius)
	var source := Vector3(at.x, 0.85, at.z)
	var omit := _perception_exclusions()
	for enemy in enemies:
		if not is_instance_valid(enemy) or not enemy.active() or not _within(at, enemy.position, radius):
			continue
		if _trace(enemy.position + Vector3.UP * 0.85, source, omit).is_empty():
			enemy.investigate(Vector2(at.x, at.z), _clock)


func _on_enemy_defeated(enemy: ElementalEnemy, by_fall: bool) -> void:
	if not enemies.has(enemy):
		return
	enemies.erase(enemy)
	if player.physical_enabled and player.kit.earn(enemy.bounty):
		coins_earned.emit(FieldKit.REWARD)
	if is_instance_valid(enemy):
		var elem := Elements.Type.STEAM if by_fall else Elements.Type.ARCANE
		fx.impact(elem, enemy.global_position + Vector3.UP * 0.5, 0.85)


func _on_enemy_bolt_fired(enemy: ElementalEnemy, element: int, origin: Vector3, dir: Vector3) -> void:
	var comps: Array[int] = [element]
	var sp := SpellRules.resolve(comps)
	sp["damage"] = 9.0
	sp["range"] = 8.0
	_projectile({"spell": sp, "credited": true, "shooter": enemy}, origin, dir, true)


func _combat_actors() -> Array[Node3D]:
	var list: Array[Node3D] = []
	for t in targets:
		if is_instance_valid(t) and t.combat_state.health > 0.0:
			list.append(t)
	for e in enemies:
		if is_instance_valid(e) and e.combat_state.health > 0.0:
			list.append(e)
	return list


func _is_combat_actor(obj: Object) -> bool:
	return obj is TrainingTarget or obj is ElementalEnemy


func refresh_book() -> void:
	if is_instance_valid(_book):
		_book.visible = not knowledge.is_unlocked("rain")


func toggle_turret() -> void:
	if not is_instance_valid(_turret):
		return
	if turret_mode < 0:
		turret_mode = Elements.Type.FIRE
	elif turret_mode == Elements.Type.FIRE:
		turret_mode = Elements.Type.LIGHTNING
	else:
		turret_mode = -1
	_turret_timer = TURRET_INTERVAL
	_turret_core.material_override = Mats.flat(Color("#494a58")) if turret_mode < 0 \
		else Mats.altar_energy(Elements.color(turret_mode), 1.9)
	if turret_mode >= 0:
		fx.cast_circle(turret_mode, _turret.global_position)


func _build_turret() -> void:
	_turret = StaticBody3D.new()
	_turret.name = "TrainingTurret"
	_turret.position = Vector3(_def.training_turret.x, 0, _def.training_turret.y)
	add_child(_turret)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 1.3, 0.7)
	shape.shape = box
	shape.position.y = 0.65
	_turret.add_child(shape)
	Build.box(_turret, Vector3(0.9, 0.25, 0.9), Vector3(0, 0.125, 0), Mats.tri("stone_wall"))
	Build.box(_turret, Vector3(0.40, 0.70, 0.40), Vector3(0, 0.6, 0), Mats.tri("stone_wall", Color("#86799b")))
	Build.box(_turret, Vector3(0.7, 0.18, 0.7), Vector3(0, 1.02, 0), Mats.metal(Color("#c2ac7e")))
	_turret_core = Build.prism(_turret, Vector3(0.4, 0.45, 0.4), Vector3(0, 1.3, 0), Mats.flat(Color("#494a58")))


# ---------- HD-2D 元素護盾 ----------

func _build_shield() -> void:
	_shield = Node3D.new()
	_shield.name = "ElementShield"
	add_child(_shield)

	_shield_circle = Build.quad(_shield, Vector2(1.70, 1.70), Vector3(0, 0.04, 0),
		Mats.shield_circle(), Vector3(-90.0, 0.0, 0.0))
	_shield_circle.name = "ShieldCircle"
	_shield_circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_shield_aura = Build.quad(_shield, Vector2(1.88, 1.88), Vector3(0, 0.88, 0), Mats.shield_aura())
	_shield_aura.name = "ShieldAura"
	_shield_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for i in 6:
		var ward := Build.prism(_shield, Vector3(0.11, 0.22, 0.07), Vector3.ZERO, Mats.altar_energy(Color.WHITE, 2.0))
		ward.name = "ShieldWard%d" % i
		ward.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shield_wards.append(ward)

	for i in 6:
		var spark := Build.box(_shield, Vector3(0.042, 0.065, 0.042), Vector3.ZERO, Mats.altar_energy(Color.WHITE, 2.4))
		spark.name = "ShieldSpark%d" % i
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shield_sparks.append(spark)

	_shield_light = OmniLight3D.new()
	_shield_light.name = "ShieldLight"
	_shield_light.position = Vector3(0, 0.72, 0.15)
	_shield_light.omni_range = 2.4
	_shield_light.omni_attenuation = 1.6
	_shield_light.shadow_enabled = false
	_shield_light.light_volumetric_fog_energy = 0.0
	_shield_light.add_to_group("magic_lights")
	_shield.add_child(_shield_light)
	_shield.visible = false


func _element_palette(e: int) -> Array[Color]:
	return SpellFx.palette(e)


func _shield_style_id(e: int) -> float:
	match e:
		Elements.Type.WATER: return 0.0
		Elements.Type.FIRE: return 1.0
		Elements.Type.LIGHTNING: return 2.0
		Elements.Type.ICE: return 3.0
		Elements.Type.EARTH: return 4.0
		Elements.Type.ARCANE: return 5.0
		Elements.Type.LIFE: return 6.0
	return 0.0


func _configure_shield_element(e: int) -> void:
	_shield_element = e
	var pal := _element_palette(e)
	var primary := pal[0]
	var accent := pal[1]
	_shield_circle.set_instance_shader_parameter("primary_color", primary)
	_shield_circle.set_instance_shader_parameter("accent_color", accent)
	_shield_aura.set_instance_shader_parameter("primary_color", primary)
	_shield_aura.set_instance_shader_parameter("accent_color", accent)
	_shield_aura.set_instance_shader_parameter("style_id", _shield_style_id(e))
	_shield_light.light_color = primary.lerp(accent, 0.35)

	for i in _shield_wards.size():
		var ward := _shield_wards[i]
		var is_arcane := e == Elements.Type.ARCANE
		if e == Elements.Type.ICE:
			ward.mesh = _sized_prism(Vector3(0.09, 0.28, 0.08))
			ward.material_override = Mats.altar_ice(Vector3(0.09, 0.28, 0.08))
		elif e == Elements.Type.EARTH:
			ward.mesh = _sized_box(Vector3(0.22, 0.26, 0.08))
			ward.material_override = Mats.altar_earth()
		elif e == Elements.Type.LIGHTNING:
			ward.mesh = _sized_box(Vector3(0.036, 0.28, 0.036))
			ward.material_override = Mats.altar_energy(accent if i % 2 == 0 else primary, 2.7)
		elif is_arcane:
			ward.mesh = _sized_prism(Vector3(0.10, 0.20, 0.07))
			ward.material_override = Mats.altar_energy(primary.lerp(accent, float(i) / 5.0), 2.5)
		else:
			ward.mesh = _sized_prism(Vector3(0.10, 0.21, 0.07))
			ward.material_override = Mats.altar_energy(primary.lerp(accent, 0.35 if i % 2 == 0 else 0.7), 2.3)

	for i in _shield_sparks.size():
		var col := primary.lerp(accent, float(i % 3) * 0.45)
		_shield_sparks[i].material_override = Mats.altar_energy(col, 2.6)


func _sized_box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m


func _sized_prism(s: Vector3) -> PrismMesh:
	var m := PrismMesh.new()
	m.size = s
	return m


func _update_shield(delta: float) -> void:
	_shield.global_position = player.global_position
	var active := player.combat_state.shield_remaining > 0.0
	_shield.visible = active
	if not active:
		_shield_was_active = false
		return
	var e: int = player.combat_state.shield_element
	if not _shield_was_active or _shield_element != e:
		_shield_was_active = true
		_shield_cast_flash = 1.0
		_configure_shield_element(e)
	_shield_cast_flash = maxf(0.0, _shield_cast_flash - delta * 3.2)

	var rem := player.combat_state.shield_remaining
	var fade := 1.0 if rem > 1.2 else (0.48 + 0.52 * (0.5 + 0.5 * sin(_clock * 14.0)))
	var pulse_speed := 10.0 if rem < 1.2 else 2.6
	_shield_circle.set_instance_shader_parameter("effect_time", _clock)
	_shield_circle.set_instance_shader_parameter("fade_alpha", fade)
	_shield_circle.set_instance_shader_parameter("pulse_speed", pulse_speed)
	_shield_aura.set_instance_shader_parameter("effect_time", _clock)
	_shield_aura.set_instance_shader_parameter("fade_alpha", fade)
	_shield_aura.set_instance_shader_parameter("cast_flash", _shield_cast_flash)
	_shield_light.light_energy = (0.72 + _shield_cast_flash * 0.85) * fade

	var orbit_r := 0.74
	for i in _shield_wards.size():
		var w := _shield_wards[i]
		var base_a := float(i) * TAU / 6.0
		match e:
			Elements.Type.FIRE:
				var a := _clock * 1.9 + base_a
				var y := 0.55 + fposmod(_clock * 0.65 + float(i) / 6.0, 1.0) * 0.72
				w.position = Vector3(cos(a) * orbit_r, y, sin(a) * orbit_r)
				w.rotation = Vector3(0.25, -a, 0.18 * sin(_clock * 8.0 + i))
			Elements.Type.WATER:
				var a := _clock * 1.45 + base_a
				var y := 0.74 + sin(_clock * 3.4 + base_a * 2.0) * 0.24
				w.position = Vector3(cos(a) * orbit_r, y, sin(a) * orbit_r)
				w.rotation = Vector3(0.2, -a + PI * 0.5, 0.35 * cos(_clock * 3.4 + i))
			Elements.Type.LIGHTNING:
				var tick := floorf(_clock * 15.0)
				var a := _clock * 2.6 + base_a + sin(tick * 3.1 + i * 5.7) * 0.22
				var y := 0.48 + fposmod(sin(tick * 2.3 + i * 7.1) * 43.7, 0.78)
				w.position = Vector3(cos(a) * orbit_r, y, sin(a) * orbit_r)
				w.rotation = Vector3(sin(tick + i) * 0.8, -a, cos(tick * 1.7 + i) * 0.9)
			Elements.Type.ICE:
				var a := _clock * 0.85 + base_a
				var y := 0.80 + (0.14 if i % 2 == 0 else -0.12) + sin(_clock * 1.8 + i) * 0.05
				w.position = Vector3(cos(a) * (orbit_r + 0.04), y, sin(a) * (orbit_r + 0.04))
				w.rotation = Vector3(0.18, -a, -0.22 if i % 2 == 0 else 0.22)
			Elements.Type.EARTH:
				var a := _clock * 0.65 + base_a
				var y := 0.70 + sin(_clock * 1.5 + i * 1.2) * 0.05
				w.position = Vector3(cos(a) * (orbit_r + 0.02), y, sin(a) * (orbit_r + 0.02))
				w.rotation = Vector3(0.0, -a + PI * 0.5, 0.08 * sin(_clock * 2.0 + i))
			Elements.Type.ARCANE:
				var track := -1.0 if i % 2 == 0 else 1.0
				var a := _clock * (1.35 * track) + base_a
				var y := 0.82 + sin(a) * 0.32 * track
				w.position = Vector3(cos(a) * (orbit_r + 0.05), y, sin(a) * (orbit_r + 0.05))
				w.rotation = Vector3(a * 0.6, -a, PI * 0.25)
			_:
				var a := _clock * 1.05 + base_a
				var y := 0.68 + sin(_clock * 2.2 + i * 1.3) * 0.20
				w.position = Vector3(cos(a) * orbit_r, y, sin(a) * orbit_r)
				w.rotation = Vector3(0.35, -a, 0.25 * sin(_clock * 2.4 + i))

	for i in _shield_sparks.size():
		var p := fposmod(_clock * (0.72 + (i % 3) * 0.16) + float(i) / 6.0, 1.0)
		var a := _clock * 1.1 + float(i) * TAU / 6.0 + p * 1.8
		var r := 0.62 + sin(p * PI) * 0.18
		_shield_sparks[i].position = Vector3(cos(a) * r, 0.14 + p * 1.35, sin(a) * r)
		_shield_sparks[i].rotation = Vector3(p * 3.0, a, PI * 0.25)


func _build_player_status_fx() -> void:
	# 正面留出臉和手，冰晶只包住下半身。
	_player_ice = Node3D.new()
	add_child(_player_ice)
	_player_ice.visible = false
	for part: Array in [
		[Vector3(0.81, 0.72, 0.57), Vector3(0, 0.36, 0.23), Vector3(0, 20, 0)],
		[Vector3(0.38, 1.08, 0.47), Vector3(-0.4, 0.51, 0.05), Vector3(0, 12, 16)],
		[Vector3(0.5, 0.9, 0.43), Vector3(0.38, 0.43, 0.02), Vector3(0, -18, -19)],
	]:
		var crystal := Build.prism(_player_ice, part[0], part[1], Mats.altar_ice(part[0]), part[2])
		crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_player_wet_root = Node3D.new()
	_player_wet_root.name = "PlayerWetFX"
	add_child(_player_wet_root)
	_player_wet_puddle = Build.quad(_player_wet_root, Vector2(1.20, 1.20), Vector3(0, 0.032, 0),
		Mats.status_wet_puddle(), Vector3(-90.0, 0.0, 0.0))
	_player_wet_puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat_a := Mats.altar_energy(Color("#38bfff"), 2.3)
	var mat_b := Mats.altar_energy(Color("#a2f4ff"), 2.5)
	for i in 8:
		var drip := Build.box(_player_wet_root, Vector3(0.038, 0.085, 0.038), Vector3.ZERO,
			mat_b if i % 2 == 0 else mat_a)
		drip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_player_wet_drips.append(drip)
	_player_wet_root.visible = false


func _update_status_fx(delta: float) -> void:
	# 角色身上的冰殼與水珠每幀跟隨。短命粒子每秒只取樣十次，離開狀態後自然散去。
	_status_timer -= delta
	var state := player.combat_state
	if _status_timer <= 0.0:
		_status_timer = 0.10
		fx.status(player, state, _clock)
		for actor in _combat_actors():
			if player.global_position.distance_squared_to(actor.global_position) <= 16.0 * 16.0:
				fx.status(actor, _actor_state(actor), _clock)
	_player_ice.visible = state.health > 0 and state.has_status("frozen")
	if _player_ice.visible:
		_player_ice.global_position = player.global_position
		_player_ice.rotation.y = player.camera_yaw
	_player_burning = state.health > 0 and (state.has_status("heavy_burning") or state.has_status("burning"))
	_player_wet_root.global_position = player.global_position
	var wet := state.health > 0 and state.is_wet_conductive() and not _player_ice.visible
	_player_wet_root.visible = wet
	if not wet:
		return
	_player_wet_puddle.set_instance_shader_parameter("effect_time", _clock)
	for i in _player_wet_drips.size():
		var speed := 1.1 + float(i % 4) * 0.17
		var phase := fposmod(_clock * speed + float(i) * 0.173, 1.0)
		var fall := clampf((phase - 0.14) / 0.86, 0.0, 1.0)
		var a := float(i) * TAU / 8.0 + 0.35
		var r := 0.34 if i % 2 == 0 else 0.22
		var start_y := 1.32 if i % 2 == 0 else 0.88
		_player_wet_drips[i].position = Vector3(cos(a) * r, lerpf(start_y, 0.05, fall * fall), sin(a) * r)


# ---------- 法術施放與場上結算 ----------

## 先驗證能否放出，讓無效落點和室內降雨保留手動佇列、免扣快捷冷卻。
func _spell_rejection(spell: Dictionary, dir: Vector3) -> String:
	match spell.cast_type:
		"rain":
			if not _def.outer_ground:
				return "室內穹頂阻隔了降雨"
		"zone", "structure", "turret_summon", "mines":
			var points := aim_points(spell, dir)
			if points.is_empty():
				return "沒有可用落點"
			if spell.cast_type in ["structure", "turret_summon"] and not _can_place(points[0]):
				return "空間不足"
			var xz := Vector2(points[0].x, points[0].z)
			if spell.cast_type == "zone" and _def.is_void(xz) and not _def.on_bridge(xz):
				return "沒有可用落點"
	return ""


func cast_spell(spell: Dictionary, origin: Vector3, direction: Vector3) -> void:
	if spell.is_empty() or not is_instance_valid(player):
		return
	var dir := Vector3(direction.x, 0, direction.z).normalized()
	if dir.is_zero_approx():
		return
	var context := {"spell": spell.duplicate(true), "credited": false}
	if spell.get("kind") == "rain":
		if not _def.outer_ground:
			feedback.emit("室內穹頂阻隔了降雨")
			return
		var changed_weather := time_of_day.weather != "rain"
		sounds.release(spell, origin)
		# 遊戲由跨區時鐘接手。單獨執行的訓練場仍可使用獨立光影節點。
		if rain_requested.has_connections():
			rain_requested.emit()
		else:
			time_of_day.set_weather("rain")
		if changed_weather:
			_credit(context)
		fx.cast_circle(Elements.Type.WATER, player.global_position)
		_ring(player.global_position, Elements.Type.WATER, 1.8)
		return
	var element: int = spell["dominant"]
	# 判定從角色胸口開始。出杖點只負責視覺，彈道需扣掉杖尖前伸的距離。
	var center := player.global_position + Vector3.UP * 0.9
	var distance: float = spell["range"]
	if distance > 0 and not _trace(center, origin, [player.get_rid()]).is_empty():
		origin = center
	var travel := maxf(0.0, distance - (origin - center).dot(dir))
	context["travel"] = travel
	var cast_type: String = str(spell.get("cast_type", SpellRules.ATOMIC_CASTS.get(element, {}).get("cast_type", "projectile")))
	if cast_type not in ["burst", "projectile"]:
		sounds.release(spell, origin)
	fx.cast_circle(element, player.global_position)
	# 以施放為單位，連發的後續彈、跳電和持續傷害不重送聲響。
	if cast_type in ["burst", "geyser_bolt", "pulse"] or element in [Elements.Type.LAVA, Elements.Type.PLASMA] \
			or (cast_type in ["beam", "projectile"] and spell["elements"].size() >= 2):
		emit_noise(player.global_position, "blast")
	if distance > 0:
		fx.muzzle(element, origin, dir)
	match cast_type:
		"cone":
			_cone(context, center, dir)
		"beam":
			_beam(context, origin, dir, travel, 0, [])
		"zone":
			_zone(context, _landing(center, dir, distance), element)
		"structure":
			_structure(context, _landing(center, dir, distance), element)
		"pulse":
			_magnet(context, _landing(center, dir, distance))
		"burst":
			_cast_burst(context, origin, dir)
		"mines":
			_deploy_mines(context, center, dir)
		"geyser_bolt":
			_cast_geyser_bolt(context, center, dir, distance)
		"turret_summon":
			_summon_auto_turret(context, _landing(center, dir, distance))
		_:
			_projectile(context, origin, dir, false)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(time_of_day):
		return
	_clock += delta
	if not _entry.is_finite():
		_entry = player.position
	# 放晴後仍有雨絲淡出與濕地反光，但不再累計雨淋時間。
	var rain := _def.outer_ground and time_of_day.weather == "rain" and time_of_day.rain_intensity > 0.15
	player.combat_state.is_concealed = is_in_mist(player.global_position)
	if rain:
		player.combat_state.rain_exposure(delta)
	for target in targets:
		target.combat_state.is_concealed = is_in_mist(target.global_position)
		if rain:
			target.combat_state.rain_exposure(delta)
	alerts.tick(_clock)
	var target_xz := Vector2(player.position.x, player.position.z)
	var omit: Array[RID] = []
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		if not is_instance_valid(enemy):
			enemies.remove_at(i)
			continue
		enemy.combat_state.is_concealed = is_in_mist(enemy.global_position)
		if rain:
			enemy.combat_state.rain_exposure(delta)
		var here := Vector2(enemy.position.x, enemy.position.z)
		var visible := Vector2.INF
		var fog := enemy.combat_state.is_concealed
		if enemy.active() and player.combat_state.health > 0.0 and enemy.awareness.in_cone(here, target_xz):
			var start := enemy.position + Vector3.UP * 0.85
			var end := player.position + Vector3.UP * 0.85
			fog = fog or player.combat_state.is_concealed or _mist_blocks(start, end)
			if not fog:
				if omit.is_empty():
					omit = _perception_exclusions()
				if _trace(start, end, omit).is_empty():
					visible = target_xz
		enemy.step_ai(delta, player, _clock, visible, fog)
	_tick_bursts(delta)
	_tick_projectiles(delta)
	_tick_zones(delta)
	_tick_bodies(delta)
	_tick_structures(delta)
	_tick_mines(delta)
	_tick_chill_patches(delta)
	_tick_env_objects(delta)
	_tick_flashes(delta)
	_tick_emitters(delta)
	_tick_turret(delta)
	_update_shield(delta)
	_update_status_fx(delta)


func _cast_burst(context: Dictionary, origin: Vector3, dir: Vector3) -> void:
	var style := str(context["spell"].get("combo_style", ""))
	var shots: Array[Dictionary] = []
	match style:
		"thermal_volley": # D04 溫差雙連彈：水彈先掛潮濕 → 緊接火彈觸發溫差熱衝擊
			shots.append({"delay": 0.0, "elements": [Elements.Type.WATER], "dom": Elements.Type.WATER, "angle": 0.0, "thermal": false})
			shots.append({"delay": 0.10, "elements": [Elements.Type.FIRE], "dom": Elements.Type.FIRE, "angle": 0.0, "thermal": true})
		"phase_trinity": # T03 相變三連：水 → 冰 → 火
			shots.append({"delay": 0.0, "elements": [Elements.Type.WATER], "dom": Elements.Type.WATER, "angle": -0.04, "thermal": false})
			shots.append({"delay": 0.10, "elements": [Elements.Type.ICE], "dom": Elements.Type.ICE, "angle": 0.0, "thermal": false})
			shots.append({"delay": 0.20, "elements": [Elements.Type.FIRE], "dom": Elements.Type.FIRE, "angle": 0.04, "thermal": true})
		_: # D01 連射冰錐：三連發定向冰錐
			for idx in 3:
				shots.append({"delay": float(idx) * 0.09, "elements": [Elements.Type.ICE], "dom": Elements.Type.ICE,
					"angle": (float(idx) - 1.0) * 0.07, "thermal": false})
	var total_dmg := float(context["spell"]["damage"]) / maxf(1.0, float(shots.size()))
	for s in shots:
		var shot_ctx := context.duplicate(true)
		var elems: Array[int] = []
		for e_id: int in s["elements"]:
			elems.append(e_id)
		shot_ctx["spell"]["elements"] = elems
		shot_ctx["spell"]["dominant"] = int(s["dom"])
		shot_ctx["spell"]["damage"] = total_dmg
		shot_ctx["thermal_shock"] = bool(s["thermal"])
		var shot_dir := dir.rotated(Vector3.UP, float(s["angle"]))
		if float(s["delay"]) <= 0.001:
			_projectile(shot_ctx, origin, shot_dir, false)
		else:
			_bursts.append({"wait": float(s["delay"]), "ctx": shot_ctx, "dir": shot_dir})


func _tick_bursts(delta: float) -> void:
	for i in range(_bursts.size() - 1, -1, -1):
		var b: Dictionary = _bursts[i]
		b["wait"] = float(b["wait"]) - delta
		if float(b["wait"]) <= 0.0:
			var shot_dir: Vector3 = b["dir"]
			# 連發期間角色可能移動，每一發都從新位置重測杖尖遮擋與剩餘射程。
			var chest := player.global_position + Vector3.UP * 0.9
			var muzzle := chest + shot_dir * Player.MUZZLE_OFFSET
			if not _trace(chest, muzzle, [player.get_rid()]).is_empty():
				muzzle = chest
			b.ctx["travel"] = b.ctx.spell.range - chest.distance_to(muzzle)
			_projectile(b.ctx, muzzle, shot_dir, false)
			_bursts.remove_at(i)


## D12／D13／D15 扇形佈設 5 枚地雷（場上共通上限 15 枚，30 秒自動引爆）。
func _deploy_mines(context: Dictionary, origin: Vector3, dir: Vector3) -> void:
	var spell: Dictionary = context["spell"]
	var dom: int = spell["dominant"]
	var style := str(spell.get("combo_style", "arc_mines"))
	for pos in _mine_positions(origin, dir, spell.range):
		if mines.size() >= MAX_MINES:
			_remove_effect(mines, 0)
		var root := Node3D.new()
		root.name = "ElementMine"
		add_child(root)
		root.global_position = pos + Vector3.UP * 0.6
		root.create_tween().tween_property(root, "global_position", pos, 0.24).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		if fx.is_soft(dom):
			fx.soft_layer().spell(dom).plant(pos)
		Build.box(root, Vector3(0.36, 0.08, 0.36), Vector3(0, 0.04, 0), Mats.metal(Color("#6a5c74")))
		var gem := Build.prism(root, Vector3(0.20, 0.16, 0.20), Vector3(0, 0.14, 0),
			Mats.altar_energy(Elements.color(dom), 2.1))
		mines.append({"node": root, "gem": gem, "pos": pos, "element": dom, "style": style,
			"context": context, "remaining": 30.0, "arm_delay": 0.25})
	_credit(context)


func _tick_mines(delta: float) -> void:
	for i in range(mines.size() - 1, -1, -1):
		var mine: Dictionary = mines[i]
		mine["remaining"] = float(mine["remaining"]) - delta
		mine["arm_delay"] = maxf(0.0, float(mine["arm_delay"]) - delta)
		var pos: Vector3 = mine["pos"]
		var triggered := float(mine["remaining"]) <= 0.0
		if not triggered and float(mine["arm_delay"]) <= 0.0:
			for actor in _combat_actors():
				if _within(pos, actor.global_position, 0.92):
					triggered = true
					break
			if not triggered and mine["style"] == "mending_mines" and _within(pos, player.global_position, 0.88) \
					and player.combat_state.health < player.combat_state.max_health:
				triggered = true
		var dom: int = mine["element"]
		if not triggered and fx.is_soft(dom) and pos.distance_to(player.global_position) < IDLE_FX_NEAR:
			fx.soft_layer().spell(dom).smolder(pos + Vector3.UP * 0.16, _clock, delta)
		if triggered:
			_detonate_mine(mine)
			_remove_effect(mines, i)


func _detonate_mine(mine: Dictionary) -> void:
	var pos: Vector3 = mine["pos"]
	var dom: int = mine["element"]
	var style := str(mine["style"])
	var ctx: Dictionary = mine["context"]
	var elems: Array = ctx["spell"]["elements"]
	_ring(pos, dom, 1.45)
	sounds.contact(dom, pos)
	fx.impact(dom, pos + Vector3.UP * 0.2, 0.85)
	if style != "mending_mines" and not ctx.get("blast_sent", false):
		ctx["blast_sent"] = true
		emit_noise(pos, "blast")
	if style == "mending_mines":
		var life_cnt := 0
		for e_id: int in elems:
			if e_id == Elements.Type.LIFE:
				life_cnt += 1
		var heal_amt := 5.0 + 5.0 * float(maxi(1, life_cnt))
		var heal_elems: Array[int] = [Elements.Type.LIFE]
		for actor in _combat_actors():
			if _within(pos, actor.global_position, 1.55):
				actor.take_spell(heal_elems, heal_amt)
		if _within(pos, player.global_position, 1.55):
			player.combat_state.apply(heal_elems, heal_amt)
	elif style == "arc_mines":
		var zap: Array[int] = [Elements.Type.LIGHTNING]
		for actor in _combat_actors():
			if _within(pos, actor.global_position, 1.55):
				_apply_actor_spell(actor, zap, 18.0)
				if _rng.randf() < 0.40:
					_actor_state(actor).try_paralyze()
	else:
		var burn: Array[int] = [Elements.Type.FIRE]
		for actor in _combat_actors():
			if _within(pos, actor.global_position, 1.55):
				_apply_actor_spell(actor, burn, 18.0)
		_environment_reactions(ctx, pos, pos + Vector3.RIGHT * 0.2, 1.4)


## T02 湧泉天雷：腳下先迸出水柱掛潮濕，同幀落雷吃滿 1.5 倍潮濕增傷。
func _cast_geyser_bolt(context: Dictionary, origin: Vector3, dir: Vector3, distance: float) -> void:
	var at := _landing(origin, dir, distance)
	_ring(at, Elements.Type.WATER, 1.55)
	fx.impact(Elements.Type.WATER, at + Vector3.UP * 0.35, 0.9)
	_spawn_beam_vfx(at + Vector3(0, 6.2, 0), at + Vector3(0, 0.2, 0), Elements.Type.LIGHTNING)
	fx.impact(Elements.Type.LIGHTNING, at + Vector3.UP * 0.25, 1.0)
	sounds.contact(Elements.Type.LIGHTNING, at)
	impact.emit(0.85)
	var water_arr: Array[int] = [Elements.Type.WATER]
	var bolt_arr: Array[int] = [Elements.Type.LIGHTNING]
	for actor in _combat_actors():
		if _within(at, actor.global_position, context.spell.radius):
			_apply_actor_spell(actor, water_arr, 8.0)
			_apply_actor_spell(actor, bolt_arr, 24.0)
			_actor_state(actor).try_paralyze(0.45)
			_credit(context)
	_environment_reactions(context, at, at + Vector3.RIGHT * 0.1, 1.5)


## T05 元素自動炮台：召喚可自動鎖定附近怪物的火焰炮塔構造物。
func _summon_auto_turret(context: Dictionary, at: Vector3) -> void:
	if not _can_place(at):
		return
	if structures.size() >= MAX_STRUCTURES:
		_remove_effect(structures, 0)
	var n := Node3D.new()
	n.name = "AutoTurretStructure"
	add_child(n)
	n.global_position = at
	Build.box(n, Vector3(0.76, 0.22, 0.76), Vector3(0, 0.11, 0), Mats.tri("stone_wall"))
	Build.box(n, Vector3(0.42, 0.62, 0.42), Vector3(0, 0.52, 0), Mats.metal(Color("#8c7864")))
	var core := Build.prism(n, Vector3(0.36, 0.38, 0.36), Vector3(0, 1.02, 0), Mats.altar_energy(Elements.color(Elements.Type.FIRE), 2.1))
	var body := Build.collider(n, Vector3(0.76, 1.15, 0.76), Vector3(0, 0.58, 0))
	structures.append({"node": n, "core": core, "orbiters": [], "body": body,
		"element": Elements.Type.FIRE, "is_auto_turret": true, "charge": 0.0,
		"context": context, "remaining": 18.0, "tick": 0.6})
	fx.raise(Elements.Type.FIRE, at)
	_credit(context)


func _fragile_ice(spell: Dictionary) -> bool:
	return spell.dominant == Elements.Type.ICE and spell.get("combo_style", "") == "" and spell.elements.size() == 1


func _projectile(context: Dictionary, origin: Vector3, dir: Vector3, hostile: bool) -> void:
	if not hostile:
		sounds.release(context.spell, origin)
	if projectiles.size() >= MAX_PROJECTILES:
		_remove_effect(projectiles, 0)
	var n := Node3D.new()
	n.name = "HostileBolt" if hostile else "SpellProjectile"
	add_child(n)
	n.global_position = origin
	var spell: Dictionary = context["spell"]
	var e: int = spell["dominant"]
	var style := str(spell.get("combo_style", ""))
	var pal := _element_palette(e)
	var rocky := e == Elements.Type.EARTH or style == "thermal_boulder"
	var core := Node3D.new()
	core.name = "Core"
	n.add_child(core)
	var orb_mesh: MeshInstance3D = null
	if rocky:
		var rock_mat := Mats.altar_earth()
		Build.box(core, Vector3(0.46, 0.42, 0.44), Vector3.ZERO, rock_mat)
		Build.box(core, Vector3(0.30, 0.26, 0.30), Vector3(0.14, 0.16, -0.08), rock_mat, Vector3(25, 35, 15))
		Build.box(core, Vector3(0.22, 0.2, 0.24), Vector3(-0.16, -0.1, 0.1), rock_mat, Vector3(-20, 15, 30))
	elif e == Elements.Type.ICE:
		core.add_child(SoftIce.bolt(style == "hail_boulder", not fx.graphics_profile().is_mobile, _fx_power(spell)))
		core.basis = Basis.looking_at(dir)
	else:
		orb_mesh = Build.quad(n, Vector2(0.625, 0.625), Vector3.ZERO, Mats.spell_orb())
		orb_mesh.set_instance_shader_parameter("primary_color", pal[0])
		orb_mesh.set_instance_shader_parameter("accent_color", pal[1])
		orb_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# 柔邊層的火球與雷球由 fx.trail() 畫頭，像素光球留給水與融合元素。
		orb_mesh.visible = not fx.is_soft(e)
	var light := OmniLight3D.new()
	light.light_color = pal[0].lerp(pal[1], 0.3)
	light.light_energy = 1.15
	light.omni_range = 2.6
	light.omni_attenuation = 1.6
	light.shadow_enabled = false
	light.light_volumetric_fog_energy = 0.0
	light.add_to_group("magic_lights")
	n.add_child(light)
	var spd := 7.0 if rocky else (13.5 if style in ["voltaic_orb", "hail_boulder", "frostburn_arrow"] else PROJECTILE_SPEED)
	projectiles.append({"node": n, "core": core, "orb": orb_mesh,
		"context": context, "dir": dir, "age": 0.0,
		"remaining": float(context.get("travel", spell.range)), "hostile": hostile, "speed": spd})


func _tick_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var bolt: Dictionary = projectiles[i]
		var n: Node3D = bolt["node"]
		bolt["age"] = float(bolt["age"]) + delta
		var age: float = bolt["age"]
		var dir: Vector3 = bolt["dir"]
		var step := minf(float(bolt["remaining"]), float(bolt["speed"]) * delta)
		var start := n.global_position
		var finish: Vector3 = start + dir * step
		var exclude: Array[RID] = []
		if bolt["hostile"]:
			if is_instance_valid(_turret):
				exclude.append(_turret.get_rid())
			var shooter: Variant = bolt["context"].get("shooter")
			if shooter is CollisionObject3D and is_instance_valid(shooter):
				exclude.append((shooter as CollisionObject3D).get_rid())
		else:
			exclude.append(player.get_rid())
		var hit := _trace(start, finish, exclude)
		if not bolt["hostile"]:
			var at: Vector3 = hit.get("position", finish)
			_environment_reactions(bolt.context, start, at, 0.45)
			if (not hit.is_empty() or step >= float(bolt.remaining)) and _fragile_ice(bolt.context.spell):
				_spawn_chill_patch(at)
		if not hit.is_empty():
			var collider: Object = hit["collider"]
			if collider == player and bolt["hostile"] and not player.physical.evading():
				var spell: Dictionary = bolt["context"]["spell"]
				var result := player.combat_state.apply(spell["elements"], spell["damage"])
				fx.reaction(hit.position, result.reaction)
				if result.get("blocked", false):
					sounds.contact(spell.dominant, hit.position, false, "blocked")
			elif not bolt["hostile"]:
				if not _is_combat_actor(collider):
					sounds.surface(bolt.context.spell.dominant, hit.position)
				_hit(collider, bolt["context"], dir)
			var element: int = bolt.context.spell.dominant
			fx.impact(element, hit.position)
			if bolt.hostile and collider == player and not player.physical.evading():
				impact.emit(0.55)
			_remove_effect(projectiles, i)
			continue
		n.global_position = finish
		var core: Node3D = bolt["core"]
		if core.has_node("IceLance"):
			# 冰錐尖端永遠朝前，只繞著飛行方向自轉。
			core.rotate_object_local(Vector3.BACK, 12.0 * delta)
		else:
			core.rotation += Vector3(2.8, 3.6, 1.9) * delta
		if is_instance_valid(bolt["orb"]):
			(bolt["orb"] as MeshInstance3D).set_instance_shader_parameter("effect_time", _clock + age)
		fx.trail(int(bolt["context"]["spell"]["dominant"]), finish, dir, delta, step)
		bolt["remaining"] = float(bolt["remaining"]) - step
		if float(bolt["remaining"]) <= 0:
			fx.impact(int(bolt["context"]["spell"]["dominant"]), finish, 0.45)
			_remove_effect(projectiles, i)


func _cone(context: Dictionary, origin: Vector3, dir: Vector3) -> void:
	var spell: Dictionary = context["spell"]
	var e: int = spell["dominant"]
	var pal := _element_palette(e)
	var distance: float = spell.range
	var touched := {}
	var reaches := PackedFloat32Array()
	for i in 9:
		var ray := dir.rotated(Vector3.UP, (float(i) - 4.0) * SpellRules.CONE_HALF_ANGLE / 4.0)
		var blocked := _trace(origin, origin + ray * distance, [player.get_rid()])
		reaches.append(origin.distance_to(blocked.get("position", origin + ray * distance)))
		if not blocked.is_empty() and not _is_combat_actor(blocked.collider) and not touched.has(blocked.rid):
			touched[blocked.rid] = true
			_hit(blocked.collider, context, ray)
	_emitters.append({"element": e, "origin": origin, "dir": dir, "reaches": reaches, "remaining": 0.45,
		"power": _fx_power(spell)})
	fx.flash(origin + dir * 1.2, pal[0].lerp(pal[1], 0.4), 1.5, 4.0, 0.4)
	for actor in _combat_actors():
		var toward := actor.global_position - player.global_position
		toward.y = 0.0
		if toward.length() <= distance and toward.normalized().dot(dir) >= cos(SpellRules.CONE_HALF_ANGLE) \
				and _clear_to(origin, actor.global_position + Vector3.UP * 0.85, actor, [player.get_rid()]):
			_hit(actor, context, dir)
			fx.impact(e, actor.global_position + Vector3.UP * 0.85 - dir * 0.3, 0.6)
	_environment_reactions(context, origin, origin + dir * distance, 0.0)


func _tick_emitters(delta: float) -> void:
	for i in range(_emitters.size() - 1, -1, -1):
		var emitter: Dictionary = _emitters[i]
		fx.spray(int(emitter["element"]), emitter["origin"], emitter["dir"], emitter["reaches"], SpellRules.CONE_HALF_ANGLE, delta,
			float(emitter["power"]))
		emitter["remaining"] = float(emitter["remaining"]) - delta
		if float(emitter["remaining"]) <= 0.0:
			_emitters.remove_at(i)


func _beam(context: Dictionary, origin: Vector3, dir: Vector3, distance: float, bounce: int, excluded: Array[RID]) -> void:
	if distance <= 0.05 or bounce > 3:
		return
	var spell: Dictionary = context["spell"]
	var e: int = spell["dominant"]
	var style := str(spell.get("combo_style", ""))
	var omit: Array[RID] = excluded.duplicate()
	if not omit.has(player.get_rid()):
		omit.append(player.get_rid())
	var hit := _trace(origin, origin + dir * distance, omit)
	var end: Vector3 = hit.get("position", origin + dir * distance)
	_spawn_beam_vfx(origin, end, e, _fx_power(spell))
	if e == Elements.Type.LIGHT and not _def.outer_ground:
		# 光束停在牆面前，保留映在附近地板及家具上的餘光，沿用特效燈池。
		var glow: Dictionary = TimeOfDay.PRESETS.indoor_light
		fx.flash(end - dir * 0.18, glow.color, glow.energy, glow.range, glow.seconds)
	_environment_reactions(context, origin, end, 0.45)
	if hit.is_empty():
		return
	var collider: Object = hit["collider"]
	if not _is_combat_actor(collider):
		sounds.surface(e, end)
	var structure := _find_structure(collider)
	if not structure.is_empty():
		if e == Elements.Type.LIGHT and int(structure["element"]) == Elements.Type.CRYSTAL:
			var reflected := dir.bounce(hit["normal"]).normalized()
			fx.impact(Elements.Type.LIGHT, end)
			_credit(context)
			_beam(context, end + reflected * 0.04, reflected, distance - origin.distance_to(end) - 0.04, bounce + 1, [])
			return
		if int(structure["element"]) == Elements.Type.MAGIC_CRYSTAL:
			if e == Elements.Type.ARCANE:
				structure["charge"] = minf(float(structure["charge"]) + float(spell["damage"]), 80.0)
				fx.impact(Elements.Type.ARCANE, end)
				_credit(context)
				return
			if e == Elements.Type.LIGHT and float(structure["charge"]) > 0:
				_credit(context)
				var charged := context.duplicate(true)
				charged["spell"]["damage"] += float(structure["charge"])
				structure["charge"] = 0.0
				fx.impact(Elements.Type.MAGIC_CRYSTAL, end)
				omit.append((collider as CollisionObject3D).get_rid())
				_beam(charged, end + dir * 0.04, dir, distance - origin.distance_to(end) - 0.04, bounce + 1, omit)
				return
	fx.impact(e, end)
	_hit(collider, context, dir)
	if e == Elements.Type.PLASMA and _is_combat_actor(collider):
		omit.append((collider as CollisionObject3D).get_rid())
		_beam(context, end + dir * 0.04, dir, distance - origin.distance_to(end) - 0.04, bounce + 1, omit)
	if e == Elements.Type.LIGHTNING and style != "scorching_arc":
		_chain(context, collider, end)


func _spawn_beam_vfx(start: Vector3, end: Vector3, e: int, power := 1.0) -> void:
	fx.beam(e, start, end, power)


## 同元素多投入一顆，畫面份量加三成五。只給特效用，傷害另由 SpellRules 算。
func _fx_power(spell: Dictionary) -> float:
	return 1.0 + 0.35 * clampi((spell["elements"] as Array).count(spell["dominant"]) - 1, 0, 2)


func _actor_state(actor: Object) -> CombatState:
	if actor is TrainingTarget:
		return (actor as TrainingTarget).combat_state
	if actor is ElementalEnemy:
		return (actor as ElementalEnemy).combat_state
	return null


func _actor_is_metal(actor: Object) -> bool:
	if actor is TrainingTarget:
		return (actor as TrainingTarget).is_metal
	if actor is ElementalEnemy:
		return (actor as ElementalEnemy).is_metal
	return false


func _apply_actor_spell(actor: Object, elements: Array, damage: float, incoming := Vector3.ZERO, stone_bonus := 0.0) -> Dictionary:
	var typed: Array[int] = []
	for e_id: int in elements:
		typed.append(e_id)
	var hit := {}
	if actor is TrainingTarget:
		hit = (actor as TrainingTarget).take_spell(typed, damage, stone_bonus)
	elif actor is ElementalEnemy:
		hit = (actor as ElementalEnemy).take_spell(typed, damage, incoming, stone_bonus)
	if not hit.is_empty():
		fx.reaction(actor.global_position + Vector3.UP * 0.74, hit.get("reaction", ""))
	return hit


func _unit_chain_radii(actor: Object) -> Vector2:
	var cs := _actor_state(actor)
	if cs != null and (cs.is_wet_conductive() or cs.statuses.has("conductive")):
		return Vector2(CHAIN_OUT_WET, CHAIN_IN_WET)
	if _actor_is_metal(actor):
		return Vector2(CHAIN_OUT_METAL, CHAIN_IN_DRY)
	var structure := _find_structure(actor)
	if not structure.is_empty() and int(structure["element"]) == Elements.Type.METAL:
		return Vector2(CHAIN_OUT_WET, CHAIN_IN_WET)
	return Vector2(CHAIN_OUT_DRY, CHAIN_IN_DRY)


## 雙圈重疊無限次數連鎖（spell_table.md S4）：
## 發電者的「連鎖圈（x）」與鄰近單位的「觸電圈（y）」重疊即導電；潮濕者雙圈大幅放大。
func _chain(context: Dictionary, first: Object, at: Vector3) -> void:
	var first_cs := _actor_state(first)
	var first_struct := _find_structure(first)
	if first_cs == null and (first_struct.is_empty() or int(first_struct["element"]) != Elements.Type.METAL):
		return
	var visited: Array[Object] = [first]
	var frontier: Array[Dictionary] = [{
		"obj": first,
		"pos": (first as Node3D).global_position if first is Node3D else at,
		"out_r": _unit_chain_radii(first).x,
	}]
	var chain_ctx := context.duplicate(true)
	while not frontier.is_empty():
		var src: Dictionary = frontier.pop_front()
		var src_pos: Vector3 = src["pos"]
		var src_tip := src_pos + Vector3.UP * 0.9
		var src_out: float = src["out_r"]
		var omitted: Array[RID] = [player.get_rid()]
		if src["obj"] is CollisionObject3D:
			omitted.append((src["obj"] as CollisionObject3D).get_rid())
		for candidate in _combat_actors():
			if visited.has(candidate):
				continue
			var cand_pos := candidate.global_position
			var cand_tip := cand_pos + Vector3.UP * 0.9
			var radii := _unit_chain_radii(candidate)
			var xz_dist := Vector2(src_pos.x, src_pos.z).distance_to(Vector2(cand_pos.x, cand_pos.z))
			if xz_dist > src_out + radii.y or _mist_blocks(src_tip, cand_tip):
				continue
			if _clear_to(src_tip, cand_tip, candidate, omitted):
				visited.append(candidate)
				_spawn_beam_vfx(src_tip, cand_tip, Elements.Type.LIGHTNING, 0.62)
				_hit(candidate, chain_ctx, Vector3.ZERO)
				frontier.append({"obj": candidate, "pos": cand_pos, "out_r": radii.x})


func _hit(collider: Object, context: Dictionary, dir: Vector3) -> void:
	var spell: Dictionary = context["spell"]
	var style := str(spell.get("combo_style", ""))
	if _is_combat_actor(collider):
		var actor := collider as Node3D
		var cs := _actor_state(collider)
		var armored := _actor_is_metal(actor) or cs.has_stone_armor() or cs.has_status("petrified")
		var multiplier := 1.25 if cs.statuses.has("vulnerable") else 1.0
		var damage: float = spell.damage * multiplier

		# D14 碎石射線：高頻破盾專長，對石甲額外削減護盾血量；D05／D06 高壓水柱專精沖融石甲化泥
		if style == "gravel_beam":
			cs.damage_stone_armor(28.0, false)
		elif style in ["hydro_beam", "vitality_jet"]:
			cs.damage_stone_armor(24.0, true)

		var result: Dictionary
		var life_ray: bool = spell.get("cast_type") == "beam" and spell.elements.count(Elements.Type.LIFE) == spell.elements.size()
		if life_ray and not cs.undead:
			result = _apply_actor_spell(collider, spell.elements, 5.0, dir)
			if not result.is_empty() and not result.blocked:
				cs.sustain_life_ray()
		elif style == "voltaic_orb":
			# D03 靜電水球：同幀三段結算（水傷 → 掛潮濕 → 同幀雷傷吃滿 1.5 倍，不連鎖）
			var water_hit := _apply_actor_spell(collider, [Elements.Type.WATER], damage * 0.35, dir)
			result = _apply_actor_spell(collider, [Elements.Type.LIGHTNING], damage * 0.65, dir)
			# 殘血目標可在水傷階段倒下，第二段這時沒有結果，仍須回饋首擊。
			if result.is_empty():
				if not water_hit.is_empty():
					sounds.contact(Elements.Type.WATER, actor.global_position, armored, water_hit.reaction)
				return
		elif bool(context.get("thermal_shock", false)) and cs.is_wet_conductive():
			# D04 溫差雙連彈第二發命中潮濕目標：蒸發潮濕並觸發溫差熱衝擊硬直（不留燃燒）
			cs.statuses.erase("wet")
			cs.statuses.erase("mud")
			var pure_arcane: Array[int] = [Elements.Type.ARCANE]
			result = _apply_actor_spell(collider, pure_arcane, damage * 1.15, dir)
			cs.try_paralyze(0.65)
			fx.impact(Elements.Type.STEAM, actor.global_position + Vector3.UP * 0.8, 0.7)
		else:
			result = _apply_actor_spell(collider, spell["elements"], damage, dir, spell.get("stone_bonus", 0.0) * multiplier)
		if result.is_empty():
			return
		sounds.contact(spell.dominant, actor.global_position, armored, result.get("reaction", ""))
		if result.damage > 0.0:
			_spell_recoil(actor, dir, spell.dominant, result, armored)
		if not life_ray or result.healed > 0 or result.damage > 0:
			_credit(context)

		# D19 烈焰射線：升級為強燃燒（Helldivers 2 高蓋低單槽）
		if style == "sear_beam" and cs.has_status("burning"):
			cs.upgrade_burn(Elements.Type.FIRE)
		elif (spell["elements"] as Array).has(Elements.Type.LIGHTNING) and style != "voltaic_orb" and style != "scorching_arc":
			cs.try_paralyze()

		var dom: int = spell["dominant"]
		if style in ["hydro_beam", "vitality_jet"]:
			_push_actor(collider, dir * 1.45)
		elif dom == Elements.Type.EARTH:
			_push_actor(collider, dir * (0.35 if style == "gravel_beam" else 0.85))
		elif dom == Elements.Type.STEAM or style == "steam_press_beam":
			_push_actor(collider, dir * 1.15)
		elif dom == Elements.Type.WATER:
			_push_actor(collider, dir * 0.45)

		if String(result.get("reaction", "")).contains("crust_shattered") or style == "thermal_boulder":
			# 陶殼震碎或冰火巨岩爆裂：對周圍單位濺射土／霜火碎片
			_ring(actor.global_position, Elements.Type.EARTH, 1.65)
			for nearby in _combat_actors():
				if nearby != collider and _within(actor.global_position, nearby.global_position, 1.75):
					_apply_actor_spell(nearby, [Elements.Type.EARTH], 12.0)

		return

	# 檢查是否命中場景互動道具（火盆、魔晶霜簇、木箱、礦車）
	if _hit_env_body(collider, context, dir):
		return

	var structure := _find_structure(collider)
	if structure.is_empty():
		return
	if int(structure["element"]) == Elements.Type.WOOD and (spell["elements"] as Array).has(Elements.Type.FIRE):
		var p: Vector3 = (structure["node"] as Node3D).global_position
		structure["remaining"] = 0.0
		var blaze_ctx := context.duplicate(true)
		blaze_ctx["heavy_blaze"] = true
		_zone(blaze_ctx, p, Elements.Type.FIRE)
		_credit(context)


## 每個目標都沿受力方向短暫回彈，連鎖與穿透共用一次鏡頭震動。
func _spell_recoil(actor: Node3D, dir: Vector3, element: int, result: Dictionary, armored: bool) -> void:
	var weight := 0.48
	match SpellFx.family(element):
		SpellFx.Family.EARTH: weight = 0.92
		SpellFx.Family.FIRE: weight = 0.72
		SpellFx.Family.SPARK: weight = 0.55
		SpellFx.Family.ICE: weight = 0.36
	if "shattered" in result.reaction or "armor_broken" in result.reaction:
		weight = 1.0
	elif armored:
		weight *= 0.55
	if dir.is_zero_approx():
		dir = player.global_position.direction_to(actor.global_position)
	var recoil: Node3D = actor.recoil
	recoil.kick(dir, weight)
	if _clock >= _next_hit_kick:
		_next_hit_kick = _clock + 0.075
		var distance := player.global_position.distance_to(actor.global_position)
		impact.emit(weight * (1.0 - smoothstep(3.0, 14.0, distance)))


func _push_actor(actor: Object, offset: Vector3) -> bool:
	var slide_mult := 1.85 if is_on_frozen_ice((actor as Node3D).global_position) else 1.0
	if actor is TrainingTarget:
		return _move_target(actor as TrainingTarget, offset * slide_mult)
	if actor is ElementalEnemy:
		return (actor as ElementalEnemy).apply_push(offset * slide_mult, true)
	return false


func is_on_frozen_ice(at: Vector3, margin := 0.25) -> bool:
	for obj: Dictionary in env_objects:
		if obj["kind"] == "puddle" and float(obj["frozen_remaining"]) > 0.0 \
				and _within(obj["pos"], at, float(obj["radius"]) + margin):
			return true
	return false


func _spawn_chill_patch(at: Vector3) -> void:
	var p := _floor_point(at)
	if _def.is_void(Vector2(p.x, p.z)) and not _def.on_bridge(Vector2(p.x, p.z)):
		return
	if _chill_patches.size() >= 6:
		_remove_effect(_chill_patches, 0)
	var root := Node3D.new()
	root.name = "ChillCloud"
	add_child(root)
	root.global_position = p
	var disc := Build.quad(root, Vector2(2.8, 2.8), Vector3.ZERO, Mats.spell_zone_pool(), Vector3(-90.0, 0.0, 0.0))
	var pal := _element_palette(Elements.Type.ICE)
	disc.set_instance_shader_parameter("primary_color", pal[0])
	disc.set_instance_shader_parameter("accent_color", pal[1])
	disc.set_instance_shader_parameter("style_id", 3.0)
	disc.set_instance_shader_parameter("fade_alpha", 0.85)
	disc.set_instance_shader_parameter("world_radius", 1.35)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chill_patches.append({"node": root, "disc": disc, "pos": p, "radius": 1.4, "remaining": 2.4})


func _tick_chill_patches(delta: float) -> void:
	for i in range(_chill_patches.size() - 1, -1, -1):
		var cp: Dictionary = _chill_patches[i]
		cp["remaining"] = float(cp["remaining"]) - delta
		var rem := float(cp["remaining"])
		var pos: Vector3 = cp["pos"]
		if is_instance_valid(cp["disc"]):
			var d := cp["disc"] as MeshInstance3D
			d.set_instance_shader_parameter("effect_time", _clock)
			d.set_instance_shader_parameter("fade_alpha", clampf(rem / 0.8, 0.0, 0.85))
		if rem > 0.2:
			fx.zone_ambient(Elements.Type.ICE, pos, 1.25, delta)
		for actor in _combat_actors():
			if _within(pos, actor.global_position, float(cp["radius"])):
				var cs := _actor_state(actor)
				if not cs.has_status("frozen"):
					cs.statuses["slow"] = maxf(float(cs.statuses.get("slow", 0.0)), 1.2)
		if rem <= 0.0:
			_remove_effect(_chill_patches, i)


## HUD 只投影落點，物理查詢和施放使用同一個世界與遮擋規則。
func aim_points(spell: Dictionary, dir: Vector3) -> PackedVector3Array:
	var origin := player.global_position + Vector3.UP * 0.9
	var distance: float = spell.range
	var points := PackedVector3Array()
	match spell.cast_type:
		"rain":
			return points
		"mines":
			return _mine_positions(origin, dir, distance)
		"zone", "geyser_bolt", "structure", "pulse", "turret_summon":
			points.append(_landing(origin, dir, distance))
		_:
			var rays := 3 if spell.cast_type == "cone" else 1
			for i in rays:
				var angle := float(i - 1) * SpellRules.CONE_HALF_ANGLE if rays == 3 else 0.0
				var end := origin + dir.rotated(Vector3.UP, angle) * distance
				points.append(_trace(origin, end, [player.get_rid()]).get("position", end))
	return points


func _mine_positions(origin: Vector3, dir: Vector3, distance: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for idx in 5:
		var ray := dir.rotated(Vector3.UP, (float(idx) - 2.0) * 0.26)
		var pos := _landing(origin, ray, distance - float(idx % 2) * 0.65)
		var xz := Vector2(pos.x, pos.z)
		if not _def.is_void(xz) or _def.on_bridge(xz):
			points.append(pos)
	return points


func _landing(origin: Vector3, dir: Vector3, distance: float) -> Vector3:
	if distance <= 0.0:
		return _floor_point(origin)
	var hit := _trace(origin, origin + dir * distance, [player.get_rid()])
	var p: Vector3 = hit.get("position", origin + dir * distance)
	if not hit.is_empty():
		p -= dir * minf(0.6, origin.distance_to(p))
	return _floor_point(p)


## 從實際命中高度往下找樓板。吧檯與走廊重疊，不能只看 XZ，也不能讓法術落在桌面上。
func _floor_point(at: Vector3) -> Vector3:
	var floor_pos := Vector3(at.x, 0.03, at.z)
	if not _def.landing_heights.is_empty() and at.y > 0.03:
		var hit := _trace(at + Vector3.UP * 0.02, floor_pos, [player.get_rid()])
		if not hit.is_empty() and hit.collider.is_in_group("upper_floors"):
			floor_pos.y = hit.position.y + 0.03
	return floor_pos


## 乾煙與 F02 共用遮蔽體積和消散規則。只有法術霧會結算元素效果與熟練。
func _mist_zone(at: Vector3, radius: float, seconds: float, context: Dictionary = {}) -> void:
	if zones.size() >= MAX_ZONES:
		_remove_effect(zones, 0)
	var dry := context.is_empty()
	var n := Node3D.new()
	n.name = "Smoke" if dry else "SpellZone"
	add_child(n)
	n.global_position = at
	var motes: Array[Node3D] = []
	# 法術霧由柔邊層畫時，像素雲片留著不顯示；乾煙是道具，沿用像素雲片。
	var soft := not dry and fx.zone_floor(Elements.Type.MIST, at, radius, seconds)
	for i in 12:
		var a := float(i) * TAU / 12.0
		var dist := radius * (0.28 if i % 3 == 0 else 0.62)
		var size := Vector2(2.3, 1.6) if dry else Vector2(2.5, 1.125)
		var puff := Build.quad(n, size, Vector3(sin(a) * dist, 0.65 + (i % 3) * 0.24, cos(a) * dist), Mats.spell_mist())
		puff.rotation.y = float(i % 4) * PI / 4.0
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.visible = not soft
		if dry:
			puff.set_instance_shader_parameter("dry_smoke", true)
		else:
			puff.position = Vector3(0, 0.35, 0)
			puff.set_instance_shader_parameter("fade_alpha", 0.0)
		motes.append(puff)
	if not dry:
		fx.impact(Elements.Type.MIST, at + Vector3.UP * 0.24, 0.8)
	zones.append({"node": n, "pool": null, "motes": motes, "element": Elements.Type.MIST, "radius": radius,
		"remaining": seconds, "tick": 0.0, "context": context, "dry": dry, "born": _clock})


func _zone(context: Dictionary, at: Vector3, element: int) -> void:
	if _def.is_void(Vector2(at.x, at.z)) and not _def.on_bridge(Vector2(at.x, at.z)):
		return
	var spell: Dictionary = context["spell"]
	var radius := clampf(float(spell["radius"]), 1.1, 2.6)
	if element == Elements.Type.MIST:
		_mist_zone(at, maxf(radius, 2.2), clampf(float(spell["duration"]), 4.0, 12.0), context)
		_credit(context)
		return
	if zones.size() >= MAX_ZONES:
		_remove_effect(zones, 0)
	var n := Node3D.new()
	n.name = "SpellZone"
	add_child(n)
	n.global_position = at
	var pal := _element_palette(element)
	var style := 3.0
	if element == Elements.Type.LAVA:
		style = 0.0
	elif element == Elements.Type.POISON:
		style = 1.0
	elif element == Elements.Type.FIRE:
		style = 2.0
	elif element == Elements.Type.SUPERCONDUCT:
		style = 4.0
	var pool_mesh := Build.quad(n, Vector2(radius * 2.1, radius * 2.1), Vector3(0, 0.03, 0),
		Mats.spell_zone_pool(), Vector3(-90.0, 0.0, 0.0))
	pool_mesh.set_instance_shader_parameter("primary_color", pal[0])
	pool_mesh.set_instance_shader_parameter("accent_color", pal[1])
	pool_mesh.set_instance_shader_parameter("style_id", style)
	pool_mesh.set_instance_shader_parameter("field_age", 0.0)
	pool_mesh.set_instance_shader_parameter("fade_alpha", 1.0)
	pool_mesh.set_instance_shader_parameter("world_radius", radius * 1.05)
	pool_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.impact(element, at + Vector3.UP * 0.1, 0.7)
	var seconds := clampf(float(spell["duration"]), 4.0, 12.0)
	pool_mesh.visible = not fx.zone_floor(element, at, radius, seconds)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.45, 0)
	light.light_color = pal[0].lerp(pal[1], 0.35)
	light.light_energy = 0.85
	light.omni_range = radius + 1.4
	light.omni_attenuation = 1.6
	light.shadow_enabled = false
	light.light_volumetric_fog_energy = 0.0
	light.add_to_group("magic_lights")
	n.add_child(light)
	zones.append({"node": n, "pool": pool_mesh, "motes": [], "element": element, "radius": radius,
		"remaining": seconds, "tick": 0.0, "context": context, "born": _clock})
	_credit(context)


const PLAYER_BURN_HEIGHT := 0.9
const PLAYER_BURN_BACK := 0.3


## 燃燒的火要包住多高的身體。
func _body_height(actor: Node3D) -> float:
	if actor is ElementalEnemy:
		return 0.75 if (actor as ElementalEnemy).kind == "mire_slime" else 1.15
	return 1.5


## 標的與怪物身上的燃燒由特效層畫；潮濕與冰凍是掛在各自身上的像素件。狀態與傷害仍在 CombatState。
func _tick_bodies(delta: float) -> void:
	var lit := true
	var spots := {}
	for actor in _combat_actors():
		var cs := _actor_state(actor)
		var heavy := cs.has_status("heavy_burning")
		if not (heavy or cs.has_status("burning")):
			continue
		var at := actor.global_position
		var id := actor.get_instance_id()
		var drift := ((at - (_body_spots.get(id, at) as Vector3)) / delta).limit_length(5.0)
		spots[id] = at
		fx.burn_body(at, _body_height(actor), drift, heavy, _clock, delta, lit)
		lit = false
	# 玩家用同一套火。火源退到紙片背後，火舌從輪廓兩側和肩後竄出，臉和手不被蓋住。
	var own := player.combat_state
	var own_heavy := own.has_status("heavy_burning")
	if own.health > 0.0 and (own_heavy or own.has_status("burning")):
		# 飄移只看角色自己走了多遠。火源的後退量跟著鏡頭轉，算進去的話轉鏡頭也會把火甩歪。
		var feet := player.global_position
		var id := player.get_instance_id()
		var drift := ((feet - (_body_spots.get(id, feet) as Vector3)) / delta).limit_length(5.0)
		spots[id] = feet
		var at := feet + Vector3(0, 0, -PLAYER_BURN_BACK).rotated(Vector3.UP, player.camera_yaw)
		fx.burn_body(at, PLAYER_BURN_HEIGHT, drift, own_heavy, _clock, delta, lit)
	_body_spots = spots


func _tick_zones(delta: float) -> void:
	for i in range(zones.size() - 1, -1, -1):
		var zone: Dictionary = zones[i]
		var n: Node3D = zone["node"]
		zone["remaining"] = float(zone["remaining"]) - delta
		zone["tick"] = float(zone["tick"]) - delta
		var e: int = zone["element"]
		var radius: float = zone["radius"]
		var motes: Array = zone["motes"]
		var age := _clock - float(zone.get("born", 0.0))
		if is_instance_valid(zone["pool"]):
			var pool := zone["pool"] as MeshInstance3D
			pool.set_instance_shader_parameter("field_age", age)
			pool.set_instance_shader_parameter("effect_time", _clock)
			pool.set_instance_shader_parameter("fade_alpha", clampf(float(zone["remaining"]) / 0.8, 0.0, 1.0))
		if e == Elements.Type.MIST:
			var dry := bool(zone.get("dry", false))
			var spread := smoothstep(0.0, 0.38, age)
			if not dry and float(zone["remaining"]) > 0.3:
				fx.zone_ambient(e, n.global_position, radius * spread, delta)
			for j in motes.size():
				var puff: MeshInstance3D = motes[j]
				if dry:
					if zone["remaining"] < 0.5:
						puff.set_instance_shader_parameter("fade_alpha", maxf(0.0, zone["remaining"] * 2.0))
					puff.position.y = 0.65 + (j % 3) * 0.24 + sin(_clock * 0.9 + j) * 0.16
				else:
					var a := TAU * j / motes.size() - age * (0.82 if j % 3 == 0 else 0.47)
					var dist := radius * spread * (0.30 if j % 3 == 0 else 0.68)
					puff.position = Vector3(sin(a) * dist, 0.33 + 0.14 * sin(age * 1.6 + j), cos(a) * dist)
					puff.set_instance_shader_parameter("fade_alpha", spread * clampf(float(zone["remaining"]) * 2.0, 0.0, 1.0))
		elif float(zone["remaining"]) > 0.3:
			fx.zone_ambient(e, n.global_position, radius, delta)
		if not zone.get("dry", false) and float(zone["tick"]) <= 0:
			zone["tick"] = ZONE_TICK
			var style := str(zone["context"]["spell"].get("combo_style", ""))
			var components: Array[int] = []
			for component: int in zone["context"]["spell"]["elements"]:
				if component != Elements.Type.MIST:
					components.append(component)
			if e != Elements.Type.MIST and not components.has(e):
				components = [e]
			for actor in _combat_actors():
				var cs := _actor_state(actor)
				if not _within(n.global_position, actor.global_position, radius) or cs.health <= 0:
					continue
				if not _clear_to(n.global_position + Vector3.UP * 0.5, actor.global_position + Vector3.UP * 0.9, actor, [player.get_rid()]):
					continue
				# 常駐領域只在首次接觸發聲。純霧及影武者的乾煙不產生命中提示。
				if not zone.get("heard_contact", false) and (e != Elements.Type.MIST or not components.is_empty()):
					sounds.contact(e, actor.global_position, _actor_is_metal(actor))
					zone["heard_contact"] = true
				if e == Elements.Type.SUPERCONDUCT:
					cs.statuses["conductive"] = 2.0
					cs.statuses["vulnerable"] = 2.0
					_ring(actor.global_position, e, 0.72)
					_apply_extra_payload_actor(zone["context"], actor, e)
				elif style == "voltaic_frost": # D08 雷霜領域：緩速＋雷擊＋20%麻痺
					cs.statuses["slow"] = 1.6
					_apply_actor_spell(actor, [Elements.Type.LIGHTNING], 6.0)
					if _rng.randf() < 0.20:
						cs.try_paralyze()
				elif e == Elements.Type.MIST:
					_apply_mist_payload(zone["context"], cs, components)
				elif not components.is_empty():
					_apply_actor_spell(actor, components, 4.0)
					if bool(zone["context"].get("heavy_blaze", false)) and cs.has_status("burning"):
						cs.upgrade_burn(Elements.Type.FIRE)
				_credit(zone["context"])
			if e == Elements.Type.MIST \
					and _within(n.global_position, player.global_position, radius) \
					and _clear_to(n.global_position + Vector3.UP * 0.5, player.global_position + Vector3.UP * 0.9, player, []):
				var support: Array[int] = []
				for component: int in components:
					if component in [Elements.Type.WATER, Elements.Type.LIFE]:
						support.append(component)
				_apply_mist_payload(zone["context"], player.combat_state, support)
		if float(zone["remaining"]) <= 0:
			_remove_effect(zones, i)


func _structure(context: Dictionary, at: Vector3, element: int) -> void:
	if not _can_place(at):
		return
	if structures.size() >= MAX_STRUCTURES:
		_remove_effect(structures, 0)
	var n := Node3D.new()
	n.name = "ElementStructure"
	add_child(n)
	n.global_position = at
	var core_mesh: MeshInstance3D = null
	var orbiters: Array[Node3D] = []
	if element in [Elements.Type.CRYSTAL, Elements.Type.MAGIC_CRYSTAL, Elements.Type.WOOD, Elements.Type.METAL]:
		var visual := FusionStructure.new()
		n.add_child(visual)
		# 切回像素特效的元素，本體也照原本的方式由地下升起。
		core_mesh = visual.build(element, orbiters, fx.is_soft(element))
	else:
		var stone := Mats.tri("stone_wall", Color("#766e72"))
		core_mesh = Build.box(n, Vector3(0.46, 1.05, 0.38), Vector3(0, 0.52, 0), stone)
		Build.box(n, Vector3(0.26, 0.78, 0.32), Vector3(-0.28, 0.39, 0.04), stone, Vector3(0, 12, 5))
		Build.box(n, Vector3(0.26, 0.84, 0.30), Vector3(0.28, 0.42, -0.04), stone, Vector3(0, -10, -6))
	var body := Build.collider(n, Vector3(0.8, 1.4, 0.45), Vector3(0, 0.7, 0))
	n.rotation.y = PI / 4.0 if element == Elements.Type.CRYSTAL else 0.0
	var data := {"node": n, "core": core_mesh, "orbiters": orbiters, "body": body,
		"element": element, "charge": 0.0, "context": context, "remaining": 12.0, "tick": 0.0}
	structures.append(data)
	fx.raise(element, at)
	if element == Elements.Type.METAL and fx.is_soft(element):
		# 鐵柱是砸下來的：聲音與震動等它著地，由 _tick_structures 送出。
		data["lands_in"] = FusionStructure.METAL_FALL
	else:
		sounds.contact(element, at)
		impact.emit(0.5)
	_credit(context)


func _tick_structures(delta: float) -> void:
	for i in range(structures.size() - 1, -1, -1):
		var structure: Dictionary = structures[i]
		structure["remaining"] = float(structure["remaining"]) - delta
		structure["tick"] = float(structure["tick"]) - delta
		var n: Node3D = structure["node"]
		var e: int = structure["element"]
		if structure.has("lands_in"):
			structure["lands_in"] = float(structure["lands_in"]) - delta
			if float(structure["lands_in"]) <= 0.0:
				structure.erase("lands_in")
				sounds.contact(e, n.global_position)
				impact.emit(0.7)
		if bool(structure.get("is_auto_turret", false)):
			if float(structure["tick"]) <= 0.0:
				structure["tick"] = 1.65
				var best_enemy: Node3D = null
				var best_d := 8.2
				for actor in _combat_actors():
					var d := n.global_position.distance_to(actor.global_position)
					if d < best_d:
						best_d = d
						best_enemy = actor
				if best_enemy != null:
					var shot_dir := (best_enemy.global_position - n.global_position)
					shot_dir.y = 0.0
					shot_dir = shot_dir.normalized()
					var fire_sp := SpellRules.resolve([Elements.Type.FIRE])
					_projectile({"spell": fire_sp, "credited": true}, n.global_position + Vector3(0, 0.95, 0) + shot_dir * 0.55, shot_dir, false)
			if float(structure["remaining"]) <= 0:
				_remove_effect(structures, i)
			continue

		if e == Elements.Type.MAGIC_CRYSTAL:
			var charge: float = float(structure["charge"])
			var mi: MeshInstance3D = structure["core"]
			mi.material_override = Mats.altar_energy(Color("#b675ff"), 1.68 if charge > 0 else 0.53)
			# 相位逐幀累加。直接用 _clock * speed 的話，充能一變角度就整段跳走。
			var spin := float(structure.get("spin", 0.0)) + delta * (1.2 + 3.6 * charge / 80.0)
			structure["spin"] = spin
			var orbiters: Array = structure["orbiters"]
			for j in orbiters.size():
				var a := spin + j * TAU / float(orbiters.size())
				(orbiters[j] as Node3D).position = Vector3(cos(a) * 0.46, 0.55 + j * 0.18 + sin(_clock * 3.0 + j) * 0.08, sin(a) * 0.46)
			# 晶芯慢慢自轉，光一明一暗；儲了能轉得更急。
			if fx.is_soft(e):
				mi.rotation.y = _clock * (1.9 if charge > 0 else 0.6)
				if n.global_position.distance_to(player.global_position) < IDLE_FX_NEAR:
					fx.hum(e, n.global_position + Vector3.UP * 1.155, _clock, delta, charge > 0)
		if float(structure["tick"]) <= 0:
			structure["tick"] = ZONE_TICK
			var extra := _extra_elements(structure["context"], e)
			if e == Elements.Type.WOOD and extra.has(Elements.Type.FIRE):
				var blaze_ctx: Dictionary = (structure["context"] as Dictionary).duplicate(true)
				blaze_ctx["heavy_blaze"] = true
				_zone(blaze_ctx, n.global_position, Elements.Type.FIRE)
				structure["remaining"] = 0.0
			var radius := 3.4 if e == Elements.Type.METAL and extra.has(Elements.Type.LIGHTNING) else 1.8
			for actor in _combat_actors():
				var cs := _actor_state(actor)
				if _within(n.global_position, actor.global_position, radius) and cs.health > 0 \
						and _clear_to(n.global_position + Vector3.UP, actor.global_position + Vector3.UP, actor,
						[(structure["body"] as CollisionObject3D).get_rid(), player.get_rid()]):
					if e == Elements.Type.WOOD:
						cs.statuses["rooted"] = 1.5
						cs.changed.emit()
						if not fx.bind(e, n.global_position, actor.global_position, actor.get_instance_id()):
							_line(n.global_position + Vector3.UP * 0.15, actor.global_position + Vector3.UP * 0.2,
								Elements.color(Elements.Type.WOOD), 0.06, 0.45)
					if _apply_extra_payload_actor(structure["context"], actor, e):
						_spawn_beam_vfx(n.global_position + Vector3.UP * 0.9, actor.global_position + Vector3.UP * 0.9, extra[0])
		if float(structure["remaining"]) <= 0:
			_remove_effect(structures, i)


func _magnet(context: Dictionary, at: Vector3) -> void:
	var repel: bool = (context["spell"]["elements"] as Array).has(Elements.Type.LIGHTNING)
	var radius: float = context.spell.radius
	_ring(at, Elements.Type.MAGNETISM, radius, repel)
	for actor in _combat_actors():
		if _actor_is_metal(actor) and _within(at, actor.global_position, radius):
			var direction := at.direction_to(actor.global_position) if repel else actor.global_position.direction_to(at)
			if _push_actor(actor, direction * 1.25):
				sounds.contact(Elements.Type.MAGNETISM, actor.global_position)
				_credit(context)
		if _within(at, actor.global_position, radius) and _clear_to(at + Vector3.UP * 0.9,
				actor.global_position + Vector3.UP * 0.9, actor, [player.get_rid()]):
			_apply_extra_payload_actor(context, actor, Elements.Type.MAGNETISM)
	for structure in structures:
		if int(structure["element"]) != Elements.Type.METAL:
			continue
		var n: Node3D = structure["node"]
		if not _within(at, n.global_position, radius):
			continue
		var movement := at.direction_to(n.global_position) if repel else n.global_position.direction_to(at)
		movement.y = 0
		var dest := n.global_position + movement * 1.25
		var body := structure["body"] as StaticBody3D
		if not (_def.is_void(Vector2(dest.x, dest.z)) and not _def.on_bridge(Vector2(dest.x, dest.z))) \
				and not body.test_move(body.global_transform, movement * 1.25):
			n.global_position = dest
			sounds.contact(Elements.Type.MAGNETISM, dest)
			_credit(context)
	for obj: Dictionary in env_objects:
		if obj["kind"] != "mine_cart":
			continue
		var cart_pos: Vector3 = obj["pos"]
		if not _within(at, cart_pos, 4.6):
			continue
		var move_dir := at.direction_to(cart_pos) if repel else cart_pos.direction_to(at)
		move_dir.y = 0.0
		if move_dir.length_squared() > 0.001:
			_launch_mine_cart(obj, move_dir.normalized(), 9.0, 0.42, context)
			_credit(context)


func _move_target(target: TrainingTarget, offset: Vector3) -> bool:
	if target.combat_state.statuses.has("rooted") or target.combat_state.statuses.has("petrified"):
		return false
	offset.y = 0
	if target.combat_state.statuses.has("frozen"):
		offset *= 1.45
	var dest := target.global_position + offset
	if _def.is_void(Vector2(dest.x, dest.z)) and not _def.on_bridge(Vector2(dest.x, dest.z)):
		return false
	if target.test_move(target.global_transform, offset):
		return false
	target.global_position = dest
	return true


# ---------- 場景環境元素物理互動（水窪導電／結冰、火盆點燃、霜晶破除、木箱引燃、熔岩凝殼） ----------

func _tick_env_objects(delta: float) -> void:
	for obj: Dictionary in env_objects:
		var kind := str(obj["kind"])
		var pos: Vector3 = obj["pos"]
		if kind == "puddle":
			var pq: MeshInstance3D = obj.get("puddle_quad")
			if is_instance_valid(pq):
				pq.set_instance_shader_parameter("effect_time", _clock)
			var frozen_rem := float(obj["frozen_remaining"])
			if frozen_rem > 0.0:
				frozen_rem = maxf(0.0, frozen_rem - delta)
				obj["frozen_remaining"] = frozen_rem
				(obj["ice_mesh"] as MeshInstance3D).visible = frozen_rem > 0.0
				for actor in _combat_actors():
					if _within(pos, actor.global_position, float(obj["radius"])):
						_actor_state(actor).statuses["slow"] = 1.2
				# 3D 由角色整合冰面速度，其他模式仍沿用原本的額外滑行。
				if not player.motion_3d and _within(pos, player.global_position, float(obj["radius"])) and player.velocity.length() > 0.5:
					var slide := Vector3(player.velocity.x, 0, player.velocity.z).normalized() * (1.25 * delta)
					if not player.test_move(player.global_transform, slide):
						player.global_position += slide
			else:
				for actor in _combat_actors():
					if _within(pos, actor.global_position, float(obj["radius"])):
						var cs := _actor_state(actor)
						if not cs.has_status("petrified") and not cs.has_status("frozen"):
							cs.statuses["wet"] = maxf(float(cs.statuses.get("wet", 0.0)), 1.5)
		elif kind == "brazier" and bool(obj["lit"]):
			for fl: MeshInstance3D in obj["flames"]:
				fl.set_instance_shader_parameter("effect_time", _clock)
			if obj.has("light"):
				var l: OmniLight3D = obj["light"]
				l.light_energy = 1.12 + sin(_clock * 9.5 + pos.x) * 0.14
		elif kind == "lava_vent":
			if is_instance_valid(obj["pool"]):
				(obj["pool"] as MeshInstance3D).set_instance_shader_parameter("effect_time", _clock)
			obj["cooled"] = maxf(0.0, float(obj["cooled"]) - delta)
		elif kind == "mine_cart" and float(obj["slide_rem"]) > 0.0:
			_step_mine_cart(obj, delta)


func _launch_mine_cart(obj: Dictionary, dir: Vector3, speed: float, duration: float, context: Dictionary) -> void:
	obj["vel"] = Vector3(dir.x, 0.0, dir.z).normalized() * speed
	obj["slide_rem"] = duration
	obj["hit_ids"] = []
	obj["slide_ctx"] = context
	obj["interacted"] = true
	sounds.contact(Elements.Type.MAGNETISM, obj.pos)
	fx.impact(Elements.Type.MAGNETISM, (obj["pos"] as Vector3) + Vector3.UP * 0.5, 0.65)


func _step_mine_cart(obj: Dictionary, delta: float) -> void:
	obj["slide_rem"] = maxf(0.0, float(obj["slide_rem"]) - delta)
	var cart: Node3D = obj["node"]
	var body: StaticBody3D = obj["body"]
	if not is_instance_valid(cart):
		obj["slide_rem"] = 0.0
		return
	var vel: Vector3 = obj["vel"]
	var step := vel * delta
	var next_xz := Vector2(cart.global_position.x + step.x, cart.global_position.z + step.z)
	if (_def.is_void(next_xz) and not _def.on_bridge(next_xz)) \
			or absf(next_xz.x) > _def.play_half.x - 0.9 or absf(next_xz.y) > _def.play_half.y - 0.9:
		obj["slide_rem"] = 0.0
		return
	var hit_ids: Array = obj["hit_ids"]
	var dir := vel.normalized()
	var wall_omit: Array[RID] = [player.get_rid()]
	if is_instance_valid(body):
		wall_omit.append(body.get_rid())
	for actor in _combat_actors():
		if actor is CollisionObject3D:
			wall_omit.append((actor as CollisionObject3D).get_rid())
	var wall_hit := _trace(cart.global_position + Vector3.UP * 0.55,
		cart.global_position + Vector3.UP * 0.55 + dir * (step.length() + 0.65), wall_omit)
	if not wall_hit.is_empty():
		obj["slide_rem"] = 0.0
		return
	cart.global_position += step
	obj["pos"] = cart.global_position
	for actor in _combat_actors():
		if hit_ids.has(actor.get_instance_id()):
			continue
		if _within(cart.global_position, actor.global_position, 1.35):
			hit_ids.append(actor.get_instance_id())
			_apply_actor_spell(actor, [Elements.Type.EARTH], 32.0)
			_push_actor(actor, dir * 2.2)
			sounds.contact(Elements.Type.EARTH, actor.global_position, true)
			fx.impact(Elements.Type.EARTH, actor.global_position + Vector3.UP * 0.6, 0.9)
			impact.emit(0.85)


func _hit_env_body(collider: Object, context: Dictionary, dir: Vector3 = Vector3.ZERO) -> bool:
	var elements: Array = context["spell"]["elements"]
	var style := str(context["spell"].get("combo_style", ""))
	var has_fire := elements.has(Elements.Type.FIRE) or elements.has(Elements.Type.LAVA) or elements.has(Elements.Type.PLASMA)
	var has_water := elements.has(Elements.Type.WATER)
	var has_bolt := elements.has(Elements.Type.LIGHTNING) or elements.has(Elements.Type.PLASMA)
	var has_heavy := elements.has(Elements.Type.EARTH) or elements.has(Elements.Type.STEAM) or style in ["hydro_beam", "vitality_jet"]
	for obj: Dictionary in env_objects:
		if obj.get("body") != collider:
			continue
		var kind := str(obj["kind"])
		var pos: Vector3 = obj["pos"]
		if kind == "station":
			_react_station(obj, context)
			return true
		if kind == "brazier":
			_react_brazier(obj, context, has_fire, has_water)
			return true
		if kind == "frost_crystal" and bool(obj.get("active", false)):
			if has_fire or has_heavy:
				sounds.contact(Elements.Type.ICE, pos)
				obj["active"] = false
				fx.impact(Elements.Type.ICE, pos + Vector3.UP * 0.6, 0.95)
				(obj["node"] as Node3D).visible = false
				(obj["body"] as StaticBody3D).collision_layer = 0
				_credit(context)
			return true
		if kind == "crate" and bool(obj.get("active", false)):
			if has_fire or has_heavy:
				sounds.contact(Elements.Type.WOOD, pos)
			if has_fire:
				obj["active"] = false
				(obj["node"] as Node3D).visible = false
				(obj["body"] as StaticBody3D).collision_layer = 0
				var blaze_ctx := context.duplicate(true)
				blaze_ctx["heavy_blaze"] = true
				_zone(blaze_ctx, pos, Elements.Type.FIRE)
				_credit(context)
			elif has_heavy:
				obj["active"] = false
				fx.impact(Elements.Type.EARTH, pos + Vector3.UP * 0.4, 0.8)
				(obj["node"] as Node3D).visible = false
				(obj["body"] as StaticBody3D).collision_layer = 0
				_credit(context)
			return true
		if kind == "mine_cart":
			if has_bolt:
				obj["interacted"] = true
				_electrify_mine_cart(obj, context)
			if has_heavy and dir.length_squared() > 0.01:
				_launch_mine_cart(obj, dir, 8.2, 0.36, context)
				_credit(context)
			return true
	return false


func _electrify_mine_cart(obj: Dictionary, context: Dictionary) -> void:
	var pos: Vector3 = obj["pos"]
	sounds.contact(Elements.Type.LIGHTNING, pos, true)
	_ring(pos, Elements.Type.LIGHTNING, 1.85)
	for actor in _combat_actors():
		if _within(pos, actor.global_position, 2.75):
			_spawn_beam_vfx(pos + Vector3.UP * 0.75, actor.global_position + Vector3.UP * 0.85, Elements.Type.LIGHTNING)
			_apply_actor_spell(actor, [Elements.Type.LIGHTNING], 16.0)
			if actor is ElementalEnemy:
				_actor_state(actor).try_paralyze()
			_chain(context, actor, actor.global_position)
			_credit(context)


func _react_station(obj: Dictionary, context: Dictionary) -> void:
	var station: ShopStation = obj.node
	var element := station.react(context.spell)
	# 射線、扇面與直接碰撞可重疊，只有外觀真的變化才播放回饋。
	if element < 0:
		return
	fx.impact(element, obj.source, 0.74)
	sounds.contact(element, obj.source)
	_credit(context)


func _react_brazier(obj: Dictionary, context: Dictionary, has_fire: bool, has_water: bool) -> void:
	# 同一次噴射可能同時命中碰撞體與反應範圍。水火混招只回應一次。
	var lit := bool(obj.lit)
	if not (has_fire and not lit or has_water and lit):
		return
	var touched: Dictionary = context.get_or_add("touched_braziers", {})
	var id := (obj.body as Node).get_instance_id()
	if touched.has(id):
		return
	touched[id] = true
	lit = not lit
	_set_brazier_lit(obj, lit)
	var pos: Vector3 = obj["pos"]
	sounds.contact(Elements.Type.FIRE, pos, false, "" if lit else "extinguished")
	fx.impact(Elements.Type.FIRE if lit else Elements.Type.STEAM, obj.get("source", pos + Vector3.UP * 0.95), 0.75)
	_credit(context)


func _set_brazier_lit(obj: Dictionary, lit: bool) -> void:
	obj["lit"] = lit
	var flame_root: Node3D = obj["flame_root"]
	flame_root.visible = lit
	if obj.has("light"):
		var light: OmniLight3D = obj["light"]
		light.visible = lit
		light.light_energy = 1.15 if lit else 0.0


func _intersects_environment(context: Dictionary, start: Vector3, end: Vector3, at: Vector3, radius: float) -> bool:
	if context.spell.get("cast_type") != "cone":
		return _segment_distance_xz(start, end, at) <= radius
	var offset := Vector2(at.x - start.x, at.z - start.z)
	var axis := Vector2(end.x - start.x, end.z - start.z)
	var angle := clampf(axis.angle_to(offset), -SpellRules.CONE_HALF_ANGLE, SpellRules.CONE_HALF_ANGLE)
	var ray := axis.rotated(angle)
	return offset.distance_to(Geometry2D.get_closest_point_to_segment(offset, Vector2.ZERO, ray)) <= radius


func _environment_reactions(context: Dictionary, start: Vector3, end: Vector3, width: float) -> void:
	var elements: Array = context["spell"]["elements"]
	var has_fire := elements.has(Elements.Type.FIRE) or elements.has(Elements.Type.LAVA)
	var has_water := elements.has(Elements.Type.WATER)
	var has_ice := elements.has(Elements.Type.ICE)
	var has_bolt := elements.has(Elements.Type.LIGHTNING) or elements.has(Elements.Type.PLASMA)
	var has_heavy := elements.has(Elements.Type.EARTH) or elements.has(Elements.Type.STEAM)

	for zone in zones:
		if zone.get("dry", false):
			continue
		var p: Vector3 = (zone["node"] as Node3D).global_position
		if not _intersects_environment(context, start, end, p, float(zone["radius"]) + width):
			continue
		if not _clear_to(start, p + Vector3.UP * 0.5, null, [player.get_rid()]):
			continue
		if elements.has(Elements.Type.LIGHT) and int(zone["element"]) == Elements.Type.MIST:
			zone["remaining"] = 0.0
			_credit(context)
		elif has_water and int(zone["element"]) == Elements.Type.LAVA:
			zone["remaining"] = 0.0
			_structure(context, p, Elements.Type.EARTH)
			_credit(context)
		elif has_water and int(zone["element"]) == Elements.Type.FIRE:
			zone["remaining"] = 0.0
			_credit(context)

	for obj: Dictionary in env_objects:
		var pos: Vector3 = obj["pos"]
		var rad := float(obj["radius"])
		if not _intersects_environment(context, start, end, pos, rad + width):
			continue
		if not _clear_to(start, pos + Vector3.UP * 0.5, obj.get("body"), [player.get_rid()]):
			continue
		var kind := str(obj["kind"])
		if kind == "puddle":
			var is_frozen := float(obj["frozen_remaining"]) > 0.0
			if has_ice and not has_fire and not is_frozen:
				obj["frozen_remaining"] = 9.0
				obj["interacted"] = true
				(obj["ice_mesh"] as MeshInstance3D).visible = true
				sounds.contact(Elements.Type.ICE, pos)
				fx.impact(Elements.Type.ICE, pos + Vector3.UP * 0.1, 0.75)
				for actor in _combat_actors():
					if _within(pos, actor.global_position, rad + 0.35):
						_apply_actor_spell(actor, [Elements.Type.ICE], 8.0)
				_credit(context)
			elif has_fire and is_frozen:
				obj["frozen_remaining"] = 0.0
				(obj["ice_mesh"] as MeshInstance3D).visible = false
				sounds.contact(Elements.Type.FIRE, pos, false, "melted")
				fx.impact(Elements.Type.STEAM, pos + Vector3.UP * 0.15, 0.65)
				_credit(context)
			elif has_bolt and not is_frozen:
				sounds.contact(Elements.Type.LIGHTNING, pos)
				# 積水導電：整灘水窪放電並以擴大潮濕圈連鎖池內與岸邊所有目標
				obj["interacted"] = true
				_ring(pos, Elements.Type.LIGHTNING, rad + 0.45)
				for actor in _combat_actors():
					if _within(pos, actor.global_position, rad + CHAIN_IN_WET):
						var cs := _actor_state(actor)
						cs.statuses["wet"] = maxf(float(cs.statuses.get("wet", 0.0)), 2.5)
						_spawn_beam_vfx(pos + Vector3.UP * 0.25, actor.global_position + Vector3.UP * 0.85, Elements.Type.LIGHTNING)
						_apply_actor_spell(actor, [Elements.Type.LIGHTNING], 14.0)
						if actor is ElementalEnemy:
							cs.try_paralyze()
						_chain(context, actor, actor.global_position)
						_credit(context)
		elif kind == "station":
			_react_station(obj, context)
		elif kind == "brazier":
			_react_brazier(obj, context, has_fire, has_water)
		elif kind == "frost_crystal" and bool(obj.get("active", false)):
			if has_fire or has_heavy:
				sounds.contact(Elements.Type.ICE, pos)
				obj["active"] = false
				fx.impact(Elements.Type.ICE, pos + Vector3.UP * 0.6, 0.95)
				(obj["node"] as Node3D).visible = false
				(obj["body"] as StaticBody3D).collision_layer = 0
				_credit(context)
		elif kind == "crate" and bool(obj.get("active", false)):
			if has_fire:
				sounds.contact(Elements.Type.WOOD, pos)
				obj["active"] = false
				(obj["node"] as Node3D).visible = false
				(obj["body"] as StaticBody3D).collision_layer = 0
				var blaze_ctx := context.duplicate(true)
				blaze_ctx["heavy_blaze"] = true
				_zone(blaze_ctx, pos, Elements.Type.FIRE)
				_credit(context)
		elif kind == "lava_vent" and float(obj["cooled"]) <= 0.0:
			if has_water or has_ice:
				obj["cooled"] = 12.5
				fx.impact(Elements.Type.STEAM, pos + Vector3.UP * 0.35, 0.9)
				_structure(context, pos, Elements.Type.EARTH)
				_credit(context)
		elif kind == "mine_cart" and has_bolt:
			obj["interacted"] = true
			_electrify_mine_cart(obj, context)


func _tick_turret(delta: float) -> void:
	if turret_mode < 0 or not is_instance_valid(_turret):
		return
	_turret_timer -= delta
	var origin := _turret.global_position + Vector3.UP * 1.3
	var aim := player.global_position + Vector3.UP * 0.9
	if origin.distance_to(aim) > TURRET_RANGE or player.combat_state.health <= 0:
		return
	if _mist_blocks(origin, aim) or not _clear_to(origin, aim, player, [_turret.get_rid()]):
		return
	if _turret_timer <= 0:
		_turret_timer = TURRET_INTERVAL
		var components: Array[int] = [turret_mode]
		var spell := SpellRules.resolve(components)
		spell["damage"] = 8.0
		spell["range"] = TURRET_RANGE
		var dir := origin.direction_to(aim)
		_projectile({"spell": spell, "credited": true}, origin + dir * 0.55, dir, true)
		turret_shots += 1


func _trace(start: Vector3, end: Vector3, excluded: Array[RID]) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(start, end, 1)
	query.exclude = _passthrough + excluded
	query.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(query)


func _clear_to(start: Vector3, end: Vector3, target: Object, excluded: Array[RID]) -> bool:
	var hit := _trace(start, end, excluded)
	return hit.is_empty() or hit.get("collider") == target


## 起點位於觀察者體內。略過自己與移動中的同伴，保留石化障礙和地形。
func _perception_exclusions() -> Array[RID]:
	var omit: Array[RID] = [player.get_rid()]
	for member in enemies:
		if is_instance_valid(member) and not member.combat_state.has_status("petrified"):
			omit.append(member.get_rid())
	return omit


func has_line_of_sight(start: Vector3, end: Vector3) -> bool:
	return not _mist_blocks(start, end) and _trace(start, end, _perception_exclusions()).is_empty()


func is_in_mist(at: Vector3) -> bool:
	for zone in zones:
		if int(zone["element"]) == Elements.Type.MIST and float(zone["remaining"]) > 0 \
				and _within((zone["node"] as Node3D).global_position, at, zone["radius"]):
			return true
	return false


func _mist_blocks(start: Vector3, end: Vector3) -> bool:
	for zone in zones:
		if int(zone["element"]) == Elements.Type.MIST and float(zone["remaining"]) > 0 \
				and _segment_distance_xz(start, end, (zone["node"] as Node3D).global_position) < float(zone["radius"]):
			return true
	return false


func _segment_distance_xz(start: Vector3, end: Vector3, point: Vector3) -> float:
	var a := Vector2(start.x, start.z)
	var b := Vector2(end.x, end.z)
	var p := Vector2(point.x, point.z)
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.00001), 0, 1)
	return p.distance_to(a + ab * t)


func _within(a: Vector3, b: Vector3, radius: float) -> bool:
	return Vector2(a.x, a.z).distance_squared_to(Vector2(b.x, b.z)) <= radius * radius


func _find_structure(collider: Object) -> Dictionary:
	for structure in structures:
		if structure["body"] == collider:
			return structure
	return {}


func _extra_elements(context: Dictionary, dominant: int) -> Array[int]:
	var extra: Array[int] = []
	for e: int in context["spell"]["elements"]:
		if e != dominant:
			extra.append(e)
	return extra


func _apply_mist_payload(context: Dictionary, state: CombatState, components: Array[int]) -> void:
	# F02 單放本身就帶潮濕。複合霧保留原有的附加元素結算。
	if components.has(Elements.Type.WATER) or context["spell"]["elements"].size() == 1:
		state.apply([Elements.Type.WATER], 0.0)
	var payload: Array[int] = []
	for e in components:
		if e != Elements.Type.WATER:
			payload.append(e)
	if payload.is_empty():
		return
	var spell: Dictionary = context["spell"]
	var damage := float(spell["damage"]) / float((spell["elements"] as Array).size()) * payload.size() * 0.25
	state.apply(payload, damage)


func _apply_extra_payload(context: Dictionary, target: TrainingTarget, dominant: int) -> bool:
	return _apply_extra_payload_actor(context, target, dominant)


func _apply_extra_payload_actor(context: Dictionary, actor: Node3D, dominant: int) -> bool:
	var extra := _extra_elements(context, dominant)
	if extra.is_empty():
		return false
	var spell: Dictionary = context["spell"]
	var damage := float(spell["damage"]) / float((spell["elements"] as Array).size()) * extra.size() * 0.25
	var result := _apply_actor_spell(actor, extra, damage)
	if result.is_empty():
		return false
	_credit(context)
	return true


func _can_place(at: Vector3) -> bool:
	if (_def.is_void(Vector2(at.x, at.z)) and not _def.on_bridge(Vector2(at.x, at.z))) \
			or absf(at.x) > _def.play_half.x - 0.6 or absf(at.z) > _def.play_half.y - 0.6:
		return false
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.1, 1.4, 1.1)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform.origin = at + Vector3.UP * 0.72
	query.margin = 0.0
	query.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _credit(context: Dictionary) -> void:
	if not context["credited"]:
		context["credited"] = true
		knowledge.record_use(context["spell"]["id"])


func _line(start: Vector3, end: Vector3, color: Color, width: float, seconds: float) -> void:
	if start.distance_to(end) < 0.02:
		return
	if _flashes.size() >= MAX_FLASHES:
		_remove_effect(_flashes, 0)
	var mi := Build.box(self, Vector3(width, width, start.distance_to(end)), (start + end) * 0.5, Mats.altar_energy(color, 2.0))
	var up := Vector3.RIGHT if absf(start.direction_to(end).dot(Vector3.UP)) > 0.98 else Vector3.UP
	mi.look_at(end, up)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flashes.append({"node": mi, "remaining": seconds, "duration": seconds})


func _ring(at: Vector3, element: int, radius: float, repel := false) -> void:
	if _flashes.size() >= MAX_FLASHES:
		_remove_effect(_flashes, 0)
	var pal := _element_palette(element)
	var root := Node3D.new()
	root.name = "PulseRing"
	add_child(root)
	root.global_position = Vector3(at.x, 0.04, at.z)
	var disc := Build.quad(root, Vector2(radius * 2.1, radius * 2.1), Vector3.ZERO,
		Mats.spell_zone_pool(), Vector3(-90.0, 0.0, 0.0))
	disc.set_instance_shader_parameter("primary_color", pal[0])
	disc.set_instance_shader_parameter("accent_color", pal[1])
	var magnetic := element == Elements.Type.MAGNETISM
	disc.set_instance_shader_parameter("style_id", (6.0 if repel else 5.0) if magnetic else 3.0)
	disc.set_instance_shader_parameter("field_age", 0.0)
	disc.set_instance_shader_parameter("fade_alpha", 1.0)
	disc.set_instance_shader_parameter("world_radius", radius * 1.05)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.visible = not fx.is_soft(element)
	if magnetic:
		fx.magnetic_pulse(at, radius, repel)
	else:
		fx.pulse(element, at, radius)
	_flashes.append({"node": root, "remaining": 0.52, "duration": 0.52, "pool": disc})


func _tick_flashes(delta: float) -> void:
	for i in range(_flashes.size() - 1, -1, -1):
		var f: Dictionary = _flashes[i]
		f["remaining"] = float(f["remaining"]) - delta
		var rem: float = f["remaining"]
		var dur: float = maxf(float(f.get("duration", 0.25)), 0.01)
		if f.has("pool") and is_instance_valid(f["pool"]):
			var disc: MeshInstance3D = f["pool"]
			disc.set_instance_shader_parameter("effect_time", _clock)
			disc.set_instance_shader_parameter("field_age", clampf((dur - rem) / 0.4, 0.0, 1.0))
			disc.set_instance_shader_parameter("fade_alpha", clampf(rem / dur, 0.0, 1.0))
		if rem <= 0.0:
			_remove_effect(_flashes, i)


func _remove_effect(collection: Array[Dictionary], index: int) -> void:
	var node: Node = collection[index]["node"]
	collection.remove_at(index)
	if is_instance_valid(node):
		node.queue_free()


func target_summaries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for target in targets:
		result.append({"name": "金屬標的" if target.is_metal else "木樁", "health": target.combat_state.health,
			"statuses": target.combat_state.statuses.duplicate(), "concealed": target.combat_state.is_concealed})
	return result
