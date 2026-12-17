extends Node
## 染坊環線的環境音跟著玩家走。播放器掛在 Main 下，換區或換季重建 GameWorld 時保留播放進度。
const Quay := preload("res://src/world/scenes/dye_quay_scene.gd")
const Hollow := preload("res://src/world/scenes/root_hollow_scene.gd")
const CLIPS := {
	"water": preload("res://assets/audio/quay_water.ogg"),
	"wheel": preload("res://assets/audio/quay_wheel.ogg"),
	"wind": preload("res://assets/audio/gorge_wind.ogg"),
	"air": preload("res://assets/audio/hollow_air.ogg"),
	"drips": preload("res://assets/audio/hollow_drips.ogg"),
}
# 峰值留給腳步、機關和警戒鈴。下方位置權重在線性音量上插值。
const TRIM_DB := {"water": -11.0, "wheel": -10.0, "wind": -6.5, "air": -10.0, "drips": -10.0}
const MARKET_GATE := {"water": 0.55}
const QUAY_GATE := {"water": 0.54, "wind": 0.52}
const GORGE_GATE := {"wind": 0.48, "air": 0.72, "drips": 0.27}
const SEWER_GATE := {"air": 0.61, "drips": 0.44}
const SILENCE := 0.0001

var _voices: Dictionary[String, AudioStreamPlayer] = {}


func update_mix(scene: SceneDef, position: Vector3, delta: float) -> void:
	if _voices.is_empty() and scene.id not in ["market", "dye_quay", "wind_gorge", "root_hollow", "sewer"]:
		return
	var targets := _levels(scene, Vector2(position.x, position.z))
	# 同步載入地形後的首幀可能很長，限制單幀增益變化，避免硬切。
	var blend := 1.0 - exp(-3.0 * minf(delta, 0.05))
	for key: String in CLIPS:
		var target: float = targets.get(key, 0.0) * db_to_linear(TRIM_DB[key])
		var voice: AudioStreamPlayer = _voices.get(key)
		if not voice:
			if target <= SILENCE:
				continue
			voice = AudioStreamPlayer.new()
			voice.stream = CLIPS[key]
			voice.volume_linear = SILENCE
			add_child(voice)
			_voices[key] = voice
			voice.play()
		var gain := lerpf(voice.volume_linear, target, blend)
		if gain <= SILENCE:
			voice.stop()
			voice.queue_free()
			_voices.erase(key)
		else:
			voice.volume_linear = gain


func _levels(scene: SceneDef, at: Vector2) -> Dictionary:
	var mix := {}
	match scene.id:
		"market":
			_gate(mix, at, scene.interactions.go_dye_quay, MARKET_GATE, 11.0)
		"dye_quay":
			mix.water = lerpf(1.0, 0.42, smoothstep(3.0, 18.0, absf(at.x)))
			mix.wheel = 1.0 - smoothstep(4.0, 17.0, at.distance_to(Quay.MILL))
			_gate(mix, at, scene.interactions.go_market, MARKET_GATE)
			_gate(mix, at, scene.interactions.go_wind_gorge, QUAY_GATE)
		"wind_gorge":
			var shelter := smoothstep(5.0, 20.0, absf(at.x))
			mix.wind = lerpf(1.0, 0.54, shelter)
			mix.water = lerpf(0.26, 0.0, shelter)
			_gate(mix, at, scene.interactions.go_dye_quay, QUAY_GATE)
			_gate(mix, at, scene.interactions.go_root_hollow, GORGE_GATE)
		"root_hollow":
			mix.air = 1.0
			mix.drips = lerpf(1.0, 0.22, smoothstep(4.0, 15.0, at.distance_to(Hollow.DRIP_CENTER)))
			_gate(mix, at, scene.interactions.go_wind_gorge, GORGE_GATE)
			_gate(mix, at, scene.interactions.go_sewer, SEWER_GATE)
		"sewer":
			_gate(mix, at, scene.interactions.go_root_hollow, SEWER_GATE, 7.5)
	return mix


## 門兩面共用同一組音量，包含進門後退 2.65 m 的落點。越靠近門越聽得到下一區。
func _gate(mix: Dictionary, at: Vector2, point: Vector2, shared: Dictionary, reach := 12.0) -> void:
	var weight := 1.0 - smoothstep(2.8, reach, at.distance_to(point))
	if weight <= 0.0:
		return
	for key: String in CLIPS:
		mix[key] = lerpf(mix.get(key, 0.0), shared.get(key, 0.0), weight)
