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

var _player: Player
var _cues: Array[AudioStreamPlayer] = []


func setup(player: Player) -> void:
	_player = player
	_player.queue.added.connect(_pick)
	_player.queue.fused.connect(_fuse)
	_player.queue.rejected.connect(_reject)
	_player.shield_raised.connect(_shield)
	_player.casting_changed.connect(_shortcut)
	_player.style_changed.connect(_silence)


func _silence() -> void:
	for voice in _cues:
		voice.stop()


## 各組聲道獨立輪替，保留上一聲的尾韻。第一次使用才分配。
func _play(bank: Array[AudioStreamPlayer], clip: AudioStream, db: float, pitch: float) -> void:
	if _player.physical_enabled:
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
