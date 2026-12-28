class_name ShortcutMachine
extends Node3D
## 只有活動部分留在這個子樹中，外框、門檻、岩壁由世界合批。
const CLICK := preload("res://assets/audio/metalClick.ogg")
const CLANK := preload("res://assets/audio/impactPlate_medium_001.ogg")
const BELL := preload("res://assets/audio/impactBell_heavy_002.ogg")
const STEP := preload("res://assets/audio/footstep04.ogg")
const TRAVEL := 0.48

var bars := Node3D.new()
var cage := Node3D.new()
var chains := Node3D.new()
var stream := Node3D.new()
var stream_offset := 0.0
var signal_lamp := Node3D.new()
var lock_body: StaticBody3D
var wheel: Node3D
var opening := false
var _lift: bool
var _upper: bool
var _heard := false


func setup(def: SceneDef) -> void:
	_lift = def.shortcut_id in WorldRoutes.HOISTS
	_upper = def.id in WorldRoutes.UPPER_ENDS
	add_child(bars)
	add_child(cage)
	add_child(chains)
	add_child(stream)
	add_child(signal_lamp)
	if _lift and _upper:
		cage.position.y = -3.6
	if def.shortcut_open:
		_opened()
	else:
		signal_lamp.hide()


## 每個會動的剛體單獨合批，保留齒輪、銅鏈、吊籠各自的旋轉或位移。
func batch_parts() -> void:
	for part: Node3D in [bars, cage, chains, wheel]:
		MeshBatcher.batch(part, 24, true)


func _opened() -> void:
	# 防墜牆與機關的柵欄分離，升起後玩家仍不能自行走入井底。
	lock_body.collision_layer = 0
	bars.hide()
	signal_lamp.show()
	cage.position.y = 0
	stream.position.x = stream_offset
	wheel.set("speed", 0.32 if _lift else -0.16)
	opening = false


func activate() -> void:
	opening = true
	_sound(CLICK, -8, 0.8)
	wheel.set("speed", 4.2)
	var t := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(bars, "position:y", 2.7, 0.64)
	t.parallel().tween_property(stream, "position:x", stream_offset, 0.64)
	t.parallel().tween_callback(_sound.bind(CLANK, -16, 0.73)).set_delay(0.16)
	t.tween_callback(_opened)
	t.tween_callback(_sound.bind(CLICK, -10, 1.05))


## 鐘樓的兩聲短鐘只有靠近才聽到一次。地下室的聲音較低、較遠。
func approach(at: Vector3) -> void:
	if not _lift or _heard or at.distance_squared_to(global_position) > 49.0:
		return
	_heard = true
	var t := create_tween()
	t.tween_callback(_chime)
	t.tween_interval(0.39)
	t.tween_callback(_chime)


func _chime() -> void:
	_sound(BELL, -14 if _upper else -19, 1.38 if _upper else 0.83)


func _sound(clip: AudioStream, db: float, pitch: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var channel := AudioStreamPlayer.new()
	channel.process_mode = Node.PROCESS_MODE_ALWAYS
	channel.stream = clip
	channel.volume_db = db
	channel.pitch_scale = pitch
	add_child(channel)
	channel.finished.connect(channel.queue_free)
	channel.play()


## 換區前後各半段。樹暫停期間只有演出往前走，戰鬥、移動和按鍵不會穿過場。
func travel(player: Player, rig: CameraRig, shade: ColorRect, departing: bool) -> void:
	var landing := player.position
	var dock := global_position + Vector3(0, 0.07, -0.86 if _lift else 0.08)
	var rise := (-1.0 if _upper else 1.0) * (1.85 if _lift else 0.94)
	var end := dock + Vector3(0, rise, 0 if _lift else -1.5)
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_SINE)
	var doorstep := global_position + Vector3(0, 0.04, 0.85)
	if departing:
		t.tween_method(player.travel_step, landing, doorstep, landing.distance_to(doorstep) / Player.SPEED)
		t.tween_method(player.travel_step, doorstep, dock, doorstep.distance_to(dock) / Player.SPEED)
	else:
		player.position = end
		player.aim_dir = Vector3.BACK
		if _lift:
			_move_cage(rise)
		rig.position.y += rise * 0.5
	t.tween_callback(_sound.bind(CLANK if _lift else STEP, -15 if _lift else -10, 0.82))
	t.tween_method(player.travel_step, dock if departing else end, end if departing else dock, TRAVEL)
	if _lift:
		t.parallel().tween_method(_move_cage, 0.0 if departing else rise, rise if departing else 0.0, TRAVEL)
	else:
		t.parallel().tween_callback(_sound.bind(STEP, -11, 1.0)).set_delay(0.22)
	t.parallel().tween_property(rig, "position:y", rig.look_offset.y + (rise * 0.5 if departing else 0.0), TRAVEL)
	t.parallel().tween_property(shade, "modulate:a", 1.0 if departing else 0.0, 0.27).set_delay(0.21 if departing else 0.0)
	if not departing:
		t.tween_method(player.travel_step, dock, doorstep, doorstep.distance_to(dock) / Player.SPEED)
		t.tween_method(player.travel_step, doorstep, landing, doorstep.distance_to(landing) / Player.SPEED)
	await t.finished


func _move_cage(y: float) -> void:
	# 主鏈每兩節重複，將收進絞盤的長度折回一對鏈節，井口上方始終接到滑輪。
	wheel.rotate_object_local(Vector3.UP, (y - cage.position.y) * 1.8)
	cage.position.y = y
	chains.position.y = wrapf(y, -0.29, 0.29)
