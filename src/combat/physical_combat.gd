class_name PhysicalCombat
extends RefCounted
## 單次出招的時間、方向、冷卻與連段。目標只存 ID，可見性與距離交給世界判斷。

enum Action { ATTACK, RUSH, SPIN, HEAVY, ROLL, EXECUTE }
const IDLE := -1
const COMBO_TIME := 0.75
const EXECUTE_RATIO := 0.30
const WINDOW := 2.2
const REACH := 1.85
const AMBUSH_REACH := 1.65
const SNEAK_SPEED := 0.45
const TIME_EPSILON := 0.000001 # 避免 60 Hz 累積誤差讓整幀的命中或冷卻多等一幀。
const LIGHT_DAMAGE := [7.0, 9.0, 11.0]
# 試玩值。hit 是由按下到命中的秒數，total 含收招，arc 為完整扇形角度。
const MOVES := [
	{"name": "普攻", "hit": 0.10, "total": 0.32, "cd": 0.0, "reach": 1.75, "arc": 125.0, "damage": 0.0},
	{"name": "突進斬", "hit": 0.19, "total": 0.43, "cd": 2.4, "reach": 1.80, "arc": 105.0, "damage": 12.0},
	{"name": "迴旋斬", "hit": 0.17, "total": 0.55, "cd": 3.6, "reach": 2.25, "arc": 360.0, "damage": 14.0},
	{"name": "重擊", "hit": 0.34, "total": 0.65, "cd": 1.6, "reach": 2.05, "arc": 110.0, "damage": 17.0},
	{"name": "翻滾", "hit": 0.0, "total": 0.30, "cd": 1.1, "reach": 0.0, "arc": 0.0, "damage": 0.0},
	{"name": "處決", "hit": 0.15, "total": 0.56, "cd": 0.0, "reach": REACH, "arc": 360.0, "damage": 0.0},
]

var hint_shown := false
var sneaking := false
var ambush := false
var action := IDLE
var elapsed := 0.0
var direction := Vector3.BACK
var combo := 0
var cooldowns: Array[float] = []
var target_id := 0
var window_left := 0.0
var in_reach := false
var target_direction := Vector3.BACK
var _chain_left := 0.0
var _struck := false
var _buffer := Vector3.ZERO


func _init() -> void:
	cooldowns.resize(MOVES.size())
	cooldowns.fill(0.0)


## 水平背面 120 度，目標轉身後須在命中幀重查。
static func behind(facing: Vector2, to_player: Vector2) -> bool:
	return to_player.length_squared() <= AMBUSH_REACH * AMBUSH_REACH and facing.dot(to_player.normalized()) <= -0.5


func toggle_sneak() -> void:
	if action != IDLE:
		return
	sneaking = not sneaking
	if not sneaking and ambush:
		clear_window()


func offer_ambush(id: int, toward: Vector3) -> void:
	if not sneaking or action != IDLE or window_left > 0.0:
		return
	target_id = id
	target_direction = toward.normalized()
	ambush = true
	in_reach = true


func cancel() -> void:
	sneaking = false
	action = IDLE
	elapsed = 0.0
	combo = 0
	_chain_left = 0.0
	_buffer = Vector3.ZERO
	clear_window()


func clear_window() -> void:
	ambush = false
	target_id = 0
	window_left = 0.0
	in_reach = false


func offer_execution(id: int) -> void:
	ambush = false
	target_id = id
	window_left = WINDOW
	in_reach = false


func prompt_id() -> int:
	return target_id if (window_left > 0.0 or ambush) and in_reach and action == IDLE else 0


func begin(request: int, forward: Vector3, confirmation := 0) -> bool:
	if request < Action.ATTACK or request > Action.ROLL or cooldowns[request] > 0.0:
		return false
	if not forward.is_finite() or forward.is_zero_approx():
		return false
	if confirmation != 0:
		if request != Action.ATTACK or confirmation != prompt_id():
			return false
		request = Action.EXECUTE
	elif request == Action.ATTACK and prompt_id() != 0:
		# 舊按壓放開時，不能把原本的普攻升格為處決。
		return false
	if action != IDLE:
		# 只容許普攻收招末段預約一次下一段。處決必須重新按鍵。
		if action == Action.ATTACK and request == action and elapsed >= 0.18 and _buffer.is_zero_approx():
			_buffer = forward
			return true
		return false
	sneaking = false
	if ambush and request != Action.EXECUTE:
		clear_window()
	action = request
	direction = target_direction if action == Action.EXECUTE else forward.normalized()
	elapsed = 0.0
	_struck = false
	cooldowns[action] = MOVES[action].cd
	if action == Action.ATTACK:
		combo = combo % 3 + 1 if _chain_left > 0.0 else 1
		_chain_left = COMBO_TIME
	else:
		combo = 0
		_chain_left = 0.0
	return true


func damage() -> float:
	if action == IDLE:
		return 0.0
	return LIGHT_DAMAGE[combo - 1] if action == Action.ATTACK else MOVES[action].damage


func covers(offset: Vector3) -> bool:
	if action == IDLE or action == Action.ROLL:
		return false
	var move: Dictionary = MOVES[action]
	return offset.length_squared() <= move.reach * move.reach and (move.arc >= 360.0 \
		or direction.dot(offset.normalized()) >= cos(deg_to_rad(move.arc * 0.5)))


## 由物理幀積分，末幀只走剩下的一段。實際移動仍受角色碰撞與場景限制。
func travel(delta: float, shoulder_roll := false) -> float:
	if action == Action.ROLL and shoulder_roll:
		return 2.5 * (_roll_progress(elapsed + delta) - _roll_progress(elapsed))
	if action not in [Action.ROLL, Action.RUSH]:
		return 0.0
	var duration := 0.18
	var distance := 2.5 if action == Action.ROLL else 3.1
	return distance * clampf((duration - elapsed) / duration, 0.0, delta / duration)


## 蹬地時已有初速，過肩加快，腳掌著地時降至零，最後 0.06 秒起身。
static func _roll_progress(seconds: float) -> float:
	var t := clampf(seconds / 0.24, 0.0, 1.0)
	return t * (0.5 + t * (2.0 - 1.5 * t))


func evading() -> bool:
	return action == Action.ROLL and elapsed < 0.15


## true 只在本次動作跨過命中點的那一幀出現。
func advance(delta: float) -> bool:
	for i in cooldowns.size():
		cooldowns[i] = 0.0 if cooldowns[i] <= delta + TIME_EPSILON else cooldowns[i] - delta
	_chain_left = 0.0 if _chain_left <= delta + TIME_EPSILON else _chain_left - delta
	if _chain_left == 0.0 and (action == IDLE or _struck):
		combo = 0
	if window_left > 0.0 and action != Action.EXECUTE:
		window_left -= delta
		if window_left <= TIME_EPSILON:
			clear_window()
	if action == IDLE:
		return false
	elapsed += delta
	if not _struck and elapsed + TIME_EPSILON >= MOVES[action].hit:
		_struck = true
		return true
	if elapsed + TIME_EPSILON >= MOVES[action].total:
		action = IDLE
		if not _buffer.is_zero_approx():
			var next := _buffer
			_buffer = Vector3.ZERO
			begin(Action.ATTACK, next)
	return false
