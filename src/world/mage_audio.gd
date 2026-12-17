extends Node
## 法師的近身提示與戰場聲。從操作結果觸發，取消、清空和過圖不會重播佇列。

const E := Elements.Type
const PICKS := {
	E.WATER: preload("res://assets/audio/mage/pick_water.ogg"),
	E.FIRE: preload("res://assets/audio/mage/pick_fire.ogg"),
	E.LIGHTNING: preload("res://assets/audio/mage/pick_lightning.ogg"),
	E.ICE: preload("res://assets/audio/mage/pick_ice.ogg"),
	E.EARTH: preload("res://assets/audio/mage/pick_earth.ogg"),
	E.ARCANE: preload("res://assets/audio/mage/pick_arcane.ogg"),
	E.LIFE: preload("res://assets/audio/mage/pick_life.ogg"),
}
const FUSE := preload("res://assets/audio/mage/fuse.ogg")
const WARD := preload("res://assets/audio/mage/ward.ogg")
const REJECT := preload("res://assets/audio/metalClick.ogg")
const STEPS := [1.0, 1.12246, 1.25992, 1.49831] # 0、2、4、7 個半音
const WATER := preload("res://assets/audio/mage/cast_water.ogg")
const ICE := preload("res://assets/audio/mage/cast_ice.ogg")
const FIRE := preload("res://assets/audio/mage/cast_fire.ogg")
const BOLT := preload("res://assets/audio/mage/cast_lightning.ogg")
const EARTH := preload("res://assets/audio/mage/cast_earth.ogg")
const ARCANE := preload("res://assets/audio/mage/cast_arcane.ogg")
const LIFE := preload("res://assets/audio/mage/cast_life.ogg")
const STEAM := preload("res://assets/audio/mage/cast_steam.ogg")
const MIST := preload("res://assets/audio/mage/cast_mist.ogg")
const SPLASH := preload("res://assets/audio/mage/hit_water.ogg")
const SHARDS := preload("res://assets/audio/mage/hit_ice.ogg")
const BLAST := preload("res://assets/audio/mage/hit_fire.ogg")
const CRACK := preload("res://assets/audio/mage/hit_lightning.ogg")
const ROCK := preload("res://assets/audio/mage/hit_earth.ogg")
const PULSE := preload("res://assets/audio/mage/hit_arcane.ogg")
const BLOOM := preload("res://assets/audio/mage/hit_life.ogg")
const METAL := preload("res://assets/audio/mage/hit_metal.ogg")
const WOOD := preload("res://assets/audio/mage/hit_wood.ogg")

## 施放主音、接觸聲、音高、融合後的第二層材質。
const VOICES := {
	E.WATER: [WATER, SPLASH, 1.0, null],
	E.FIRE: [FIRE, BLAST, 1.0, null],
	E.LIGHTNING: [BOLT, CRACK, 1.0, null],
	E.ICE: [ICE, SHARDS, 1.0, null],
	E.EARTH: [EARTH, ROCK, 1.0, null],
	E.ARCANE: [ARCANE, PULSE, 1.0, null],
	E.LIFE: [LIFE, BLOOM, 1.0, null],
	E.STEAM: [STEAM, SPLASH, 1.0, FIRE],
	E.MIST: [MIST, SPLASH, 1.0, ICE],
	E.WOOD: [WOOD, WOOD, 0.84, LIFE],
	E.POISON: [WATER, SPLASH, 0.73, ARCANE],
	E.LAVA: [FIRE, BLAST, 0.76, EARTH],
	E.PLASMA: [BOLT, CRACK, 0.83, FIRE],
	E.CRYSTAL: [ICE, SHARDS, 0.76, METAL],
	E.SUPERCONDUCT: [ICE, CRACK, 1.18, BOLT],
	E.METAL: [METAL, METAL, 0.85, EARTH],
	E.LIGHT: [ARCANE, PULSE, 1.32, LIFE],
	E.MAGNETISM: [BOLT, METAL, 0.69, METAL],
	E.MAGIC_CRYSTAL: [ARCANE, SHARDS, 0.94, ICE],
}

## 如同近戰，無視窗的快速邏輯回歸預設靜音。實際錄音與音效測試會啟用。
var enabled := DisplayServer.get_name() != "headless"
var _player: Player
var _cues: Array[AudioStreamPlayer] = []
var _casts: Array[AudioStreamPlayer] = []
var _hits: Array[AudioStreamPlayer] = []
var _hit_wait := 0.0
var _surface_wait := 0.0
var _variation := 0


func setup(player: Player) -> void:
	_player = player
	_player.queue.added.connect(_pick)
	_player.queue.fused.connect(_fuse)
	_player.queue.rejected.connect(_reject)
	_player.shield_raised.connect(_shield)
	_player.casting_changed.connect(_shortcut)
	_player.style_changed.connect(_silence)


func _silence() -> void:
	for voice in _cues + _casts + _hits:
		voice.stop()
	_hit_wait = 0.0
	_surface_wait = 0.0


## 各組聲道獨立輪替，保留上一聲的尾韻。第一次使用才分配。
func _play(bank: Array[AudioStreamPlayer], clip: AudioStream, db: float, pitch: float) -> void:
	if not enabled or _player.physical_enabled:
		return
	while bank.size() < 4:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		bank.append(voice)
	var channel: AudioStreamPlayer = bank.pop_front()
	bank.append(channel)
	channel.stream = clip
	channel.volume_db = db
	channel.pitch_scale = pitch
	channel.play()


func _pick(element: int, depth: int) -> void:
	if element in PICKS:
		_play(_cues, PICKS[element], -12.0, STEPS[depth - 1])


func _fuse(product: int) -> void:
	var pair: Array = Elements.INFO[product].ingredients
	_play(_cues, FUSE, -11.0, 1.0)
	_play(_cues, PICKS[pair[1]], -16.0, 0.8)


func _reject() -> void:
	_play(_cues, REJECT, -14.0, 0.68)


func _shield(element: int) -> void:
	_play(_cues, WARD, -10.0, 1.0)
	_play(_cues, PICKS[element], -13.0, 0.85)


func _shortcut() -> void:
	if _player.armed_shortcut >= 0:
		var spell := _player.knowledge.shortcut_spell(_player.armed_shortcut)
		if not spell.is_empty():
			var e: int = spell.dominant
			_play(_cues, PICKS.get(e, FUSE), -13.0, 1.12)


func _physics_process(delta: float) -> void:
	_hit_wait = maxf(0.0, _hit_wait - delta)
	_surface_wait = maxf(0.0, _surface_wait - delta)


func _pitch() -> float:
	# 不動戰鬥的隨機序列。連射時依序輕微變調。
	_variation = (_variation + 1) % 5
	return [0.98, 1.0, 1.04, 0.965, 1.02][_variation]


func release(spell: Dictionary, at: Vector3) -> void:
	var e: int = spell.dominant
	var tone: Array = VOICES[e]
	var db := -9.5 - _distance_loss(at)
	var pitch := _pitch() * float(tone[2])
	var kind: String = spell.get("cast_type", "projectile")
	if kind == "rain":
		_play(_casts, MIST, db, 0.83)
		_play(_casts, WATER, db - 3.0, 0.69)
		return
	if kind == "burst":
		db -= 2.5
		pitch *= 1.22
	elif kind in ["cone", "beam"]:
		# 近身命中與起手同幀，縮短起音並為接觸聲留空間。
		db -= 3.0
		pitch *= 1.12
	_play(_casts, tone[0], db, pitch)
	if tone[3] != null:
		_play(_casts, tone[3], db - 5.0, pitch)
	elif kind != "burst":
		# 雙元素組招留下輕一層副音。連射則由每一發實際出膛決定音色。
		for other: int in spell.elements:
			if other != e:
				_play(_casts, VOICES[other][0], db - 6.0, pitch)
				break


func _distance_loss(at: Vector3) -> float:
	return 24.0 * smoothstep(2.5, 18.0, at.distance_to(_player.global_position))


func contact(e: int, at: Vector3, metal := false, reaction := "") -> void:
	# 同幀的穿透、連鎖、扇形多目標只響一次，仍能分辨每隔 90 ms 的冰錐。
	if _hit_wait > 0.0:
		return
	_hit_wait = 0.06
	var tone: Array = VOICES[e]
	var pitch := _pitch() * float(tone[2])
	var db := -8.0 - _distance_loss(at)
	var clip: AudioStream = tone[1]
	if "shattered" in reaction or "frozen" in reaction:
		clip = SHARDS
	elif "extinguished" in reaction or "melted" in reaction:
		clip = STEAM
	elif "blocked" in reaction:
		clip = WARD
	if clip == SHARDS or clip == SPLASH:
		db += 1.5
	_play(_hits, clip, db, pitch)
	if metal and clip != METAL:
		_play(_hits, METAL, db - 5.0, 1.05)


func surface(e: int, at: Vector3) -> void:
	if _surface_wait > 0.0 or _hit_wait > 0.0:
		return
	_surface_wait = 0.1
	_play(_hits, VOICES[e][1], -16.0 - _distance_loss(at), 0.78 * _pitch())
