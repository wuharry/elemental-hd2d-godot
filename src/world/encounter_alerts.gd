class_name EncounterAlerts
extends Node
## 每個 SpellRuntime 各有一份。通報只分享事發位置，受報者自行取得視線。
signal mobilize(spec: Dictionary, point: Vector2, event_id: int)

const SUSPICION := preload("res://assets/audio/impactMetal_light_002.ogg")
const DISCOVERY := preload("res://assets/audio/impactBell_heavy_002.ogg")

var reserves: Array[Dictionary] = []
var _members: Array[ElementalEnemy]
var _listener: Player
var _active := {}
var _serial := 0
var _now := 0.0
var _sound: AudioStreamPlayer
var _quiet_until := 0.0


func setup(members: Array[ElementalEnemy], listener: Player) -> void:
	_members = members
	_listener = listener
	if DisplayServer.get_name() != "headless":
		_sound = AudioStreamPlayer.new()
		add_child(_sound)


## 遭遇重置時忘掉待命後備與進行中的通報。
func clear() -> void:
	reserves.clear()
	_active.clear()


func tick(now: float) -> void:
	_now = now
	if _active.is_empty():
		return
	for key: String in _active.keys():
		var calm := true
		for other in _members:
			if is_instance_valid(other) and other.active() and _key(other) == key and not other.awareness.resting():
				calm = false
				break
		if calm:
			_active.erase(key)


func _key(enemy: ElementalEnemy) -> String:
	var a := enemy.awareness
	return a.social + "/" + a.group_id + ("/" + enemy.kind if a.social == "pack" else "")


func _leader(sender: ElementalEnemy) -> ElementalEnemy:
	for other in _members:
		if is_instance_valid(other) and other.active() and not other.combat_state.is_immobilized() \
				and other.awareness.role == "captain" and _key(other) == _key(sender) \
				and sender.position.distance_to(other.position) <= sender.awareness.report_range:
			return other
	return null


func noticed(sender: ElementalEnemy, point: Vector2, confirmed: bool) -> void:
	# 同一批怪物不疊音，確認聲可取代較輕的起疑聲。
	var distance := _listener.position.distance_to(sender.position)
	if _sound and distance <= 13.0 and (_now >= _quiet_until or (confirmed and _sound.stream == SUSPICION)):
		_sound.stream = DISCOVERY if confirmed else SUSPICION
		_sound.volume_db = -7.0 - distance
		_sound.play()
		_quiet_until = _now + 0.55
	var a := sender.awareness
	var key := _key(sender)
	if a.social == "solo" or _active.has(key):
		return
	var origin := sender
	if a.social == "squad":
		if not confirmed or a.role != "sentry":
			return
		origin = _leader(sender)
		if origin == null:
			return
	elif confirmed:
		return
	_serial += 1
	_active[key] = _serial
	for other in _members:
		if other == sender or not is_instance_valid(other) or not other.active() or _key(other) != key:
			continue
		if origin.position.distance_to(other.position) <= origin.awareness.report_range:
			other.investigate(point, _now, _serial)
	if a.social == "squad":
		for i in range(reserves.size() - 1, -1, -1):
			var spec := reserves[i]
			if spec.group_id == a.group_id:
				reserves.remove_at(i)
				mobilize.emit(spec, point, _serial)
