extends RefCounted
## 投擲物和法術的碰撞仍由現場物理處理。僅調整 3D 角色手邊的顯示節點。
var _prop: Node3D
var _stone: Node3D
var _spent := 0.
var _flat: Sprite3D
var _layers := 0


func throw_from(model: Node3D) -> void:
	_detach()
	_prop = model
	_spent = 0.


func cast_from(world: SpellRuntime, spell: Dictionary) -> void:
	_clear_stone()
	if spell.get("dominant")!=Elements.Type.EARTH and spell.get("combo_style")!="thermal_boulder": return
	for projectile: Dictionary in world.projectiles:
		if not projectile.hostile and projectile.age==0. and projectile.context.spell.id==spell.id:
			_stone = projectile.core
			_stone.scale = Vector3.ONE*.01
			break


func _detach() -> void:
	if is_instance_valid(_prop):
		_prop.get_child(0).transform = Transform3D.IDENTITY
	_prop = null


func _clear_stone() -> void:
	if is_instance_valid(_stone): _stone.scale = Vector3.ONE
	_stone = null


func _restore_trail() -> void:
	if is_instance_valid(_flat): _flat.layers = _layers
	_flat = null


func reset() -> void:
	_detach()
	_clear_stone()
	_restore_trail()


func advance(world: SpellRuntime, palm: Node3D, cast: float, delta: float) -> void:
	# 新地圖重建戰鬥節點，切回原本的角色或卸載展示時恢復原值。
	var flat := world.melee._trail
	if _flat!=flat:
		_restore_trail()
		_flat = flat
		_layers = flat.layers
	var stroke := world.player.physical_enabled and flat.frame_coords.y!=Player.Action.ROLL
	flat.layers = 0 if stroke else _layers
	if is_instance_valid(_stone):
		if cast>=.565 or cast==0.:
			_clear_stone()
		else:
			_stone.scale = Vector3.ONE*lerpf(.01,1.,smoothstep(.394,.565,cast))
	if not is_instance_valid(_prop): return
	var player := world.player
	if player.throw_left<=0. or _prop.is_queued_for_deletion() or not _prop.is_inside_tree():
		_detach()
		return
	# 加速時物件仍在指間，指尖張開後交接回原有飛行線，短投在碰地前結束。
	var fast := player.thrown_item>=FieldKit.Item.STAR
	_spent = maxf(_spent+delta,Player.THROW_RECOVERY-player.throw_left)
	var detach := .026 if fast else .041
	var end := .081 if fast else .102
	if _spent>=end:
		_detach()
		return
	var prop_mesh: Node3D = _prop.get_child(0)
	var grip := palm.global_transform.orthonormalized()
	var from := _prop.global_position
	# 貼牆時沿用場上道具的安全位置。只追蹤握點附近，傳送或切場景不拉回。
	if from.distance_squared_to(grip.origin)>2.25:
		_detach()
		return
	var hit := world._trace(from,grip.origin,world._perception_exclusions())
	if not hit.is_empty():
		grip.origin = from.move_toward(hit.position,maxf(0.,from.distance_to(hit.position)-.13))
	var free := smoothstep(detach,end,_spent)
	prop_mesh.global_transform = grip.interpolate_with(_prop.global_transform,free)
