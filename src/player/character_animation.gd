extends RefCounted
## 圖集欄位與手持武器的原生像素位移，供產生器與遊戲播放共用。

const IDLE_FRAMES := 4
const WALK_FRAMES := 6
const ROLL_ANGLES := [8, 36, 86, 147, 210, 269, 318, 346, 358]
const WALK_START := IDLE_FRAMES
const COLUMNS := IDLE_FRAMES + WALK_FRAMES
const ROWS := 3
const BLINK_FRAME := 3
const IDLE_CYCLE := [0, 1, 2, 1]

# 0–2 是呼吸，3 是眨眼；4–9 是走路：4–6 遠側腳著地、7–9 近側腳著地，每格都有一隻腳在地上。
# 武器與掌心使用同一個位移。走路時只上下起伏，比軀幹晚一格到達最高點。
const STAFF_OFFSETS := [
	Vector2i(0, 0), Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, 0),
	Vector2i(0, 0), Vector2i(0, 0), Vector2i(0, -1),
	Vector2i(0, 0), Vector2i(0, 0), Vector2i(0, -1),
]


static func staff_offset(column: int) -> Vector2i:
	return STAFF_OFFSETS[column]


# 原生圖格左上為原點，x 向右、y 向下。背面在繪製時反轉，向左再由顯示層鏡像。
enum Facing { FRONT, BACK, SIDE }
const FRAME_SIZE := Vector2i(56, 48)
const FEET := Vector2(31.5, 47.0)
const GRIP := Vector2(20.5, 38.5)
const BREATH_PERIOD := 0.8

class Pose:
	var shoulder: Vector2i
	var back: Vector2i
	var head: Vector2i
	var hat: Vector2i
	var near_foot := Vector2i(32, 43)
	var far_foot := Vector2i(27, 43)
	var main_hand: Vector2
	var off_hand: Vector2i
	var hem := 0

	func tip(grip_pixel: Vector2, light_pixel: Vector2) -> Vector2:
		return main_hand + light_pixel - grip_pixel


static var _poses: Dictionary[Vector2i, Pose] = {}


## 每個方向與動作只建一次，共用資料不可改寫。
static func pose(row: int, column: int) -> Pose:
	var key := Vector2i(column, row)
	if _poses.has(key):
		return _poses[key]
	var p := Pose.new()
	var side := row == Facing.SIDE
	var body := Vector2i.ZERO
	var hat_delay := 0
	var swing := 0
	if column >= WALK_START:
		var step := column - WALK_START
		body = Vector2i(int(side), [0, -1, 0, 0, -1, 0][step])
		hat_delay = [0, 0, -1, 0, 0, -1][step]
		p.hem = [1, 1, 0, 0, -1, -1][step]
		swing = [1, 2, 1, -1, -2, -1][step]
		# 前三格遠腳著地，後三格近腳著地。側向伸腿，正背面留一格靴間空隙。
		p.far_foot.y += [0, 0, 0, -2, -3, -1][step]
		p.near_foot.y += [-2, -3, -1, 0, 0, 0][step]
		if side:
			p.far_foot.x += [0, -1, -2, -2, -1, 0][step]
			p.near_foot.x += [0, 2, 3, 3, 2, 0][step]
		else:
			p.near_foot.x += [0, 0, 0, 0, 1, 1][step]
	else:
		body.y = [0, -1, 0, 0][column]
		hat_delay = [0, 0, -1, 0][column]
	p.shoulder = Vector2i(25, 35) + body
	p.back = p.shoulder + Vector2i(6, 0)
	p.head = Vector2i(20, 19) + body
	if row == Facing.BACK and column == BLINK_FRAME:
		p.head.y += 1
	p.hat = Vector2i(14 + body.x, 3 + hat_delay)
	p.main_hand = GRIP + Vector2(staff_offset(column))
	p.off_hand = Vector2i(37 + swing - int(side), 42) + body
	_poses[key] = p
	return p


# 由側身蹬地，前臂收至胸前，肩膀前送、雙膝收起，再先伸出前腳著地。
# 獨立骨架，不改寫站立或走路用的快取。
static func roll_pose(frame: int) -> Pose:
	var tuck: int = [1, 3, 5, 6, 6, 5, 4, 2, 0][frame]
	var p := Pose.new()
	p.head = Vector2i(21 + tuck / 4, 19 + mini(5, tuck))
	p.hat = p.head - Vector2i(7, 16)
	p.shoulder = Vector2i(25 - tuck / 2, 35 - tuck / 2)
	p.back = p.shoulder + Vector2i(6, 0)
	p.near_foot += Vector2i(3 if frame > 5 else -tuck, -tuck)
	p.far_foot += Vector2i(-3 if frame < 3 else 0, -mini(6, tuck + 2))
	p.main_hand = GRIP + Vector2(3 + tuck, 1)
	p.off_hand = Vector2i(37, 41 - tuck / 2)
	p.hem = 1 if frame < 4 else -1
	return p


static func frame_at(seconds: float, walking: bool, walk_fps: float, blink_period: float) -> int:
	if walking:
		return WALK_START + int(seconds * walk_fps) % WALK_FRAMES
	if seconds >= blink_period and fmod(seconds, blink_period) < 0.12:
		return BLINK_FRAME
	return IDLE_CYCLE[int(fmod(seconds, BREATH_PERIOD) / BREATH_PERIOD * IDLE_CYCLE.size())]


## 共用衣物與握點。收腳、踏出、回身用同一組六格步態，不改寫快取骨架。
static func combat_column(combat: PhysicalCombat) -> int:
	if combat.action == PhysicalCombat.Action.ROLL:
		var progress: float = combat.elapsed / PhysicalCombat.MOVES[combat.action].total
		return mini(ROLL_ANGLES.size() - 1, int(progress * ROLL_ANGLES.size()))
	var hit: float = PhysicalCombat.MOVES[combat.action].hit
	if combat.elapsed < hit * 0.65:
		return WALK_START + 5
	if combat.elapsed < hit:
		return WALK_START + 4
	return WALK_START + mini(3, int((combat.elapsed - hit) * 15.0))


static func blade_angle(combat: PhysicalCombat) -> float:
	if combat.action == PhysicalCombat.IDLE:
		return 0.0
	var move: Dictionary = PhysicalCombat.MOVES[combat.action]
	var windup := smoothstep(0.0, move.hit * 0.6, combat.elapsed)
	var strike := smoothstep(move.hit * 0.62, move.hit + 0.045, combat.elapsed)
	var recover := smoothstep(move.hit + 0.045, move.total, combat.elapsed)
	var reverse := combat.combo == 2
	var start := -1.55 if reverse else 0.75
	var finish := 0.88 if reverse else -1.97
	if combat.action == PhysicalCombat.Action.SPIN:
		return lerpf(start * windup, -TAU, strike)
	if combat.action == PhysicalCombat.Action.HEAVY:
		start = 1.55
		finish = -2.18
	return lerpf(start * windup, finish, strike) * (1.0 - recover)
