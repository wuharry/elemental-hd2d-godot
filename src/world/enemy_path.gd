class_name EnemyPath
extends RefCounted
## 只在直線移動受阻後，沿角色實際碰撞形狀找短繞路。路點不包含玩家資訊。
const CELL := 0.68
const LIMIT := 128
const STEPS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


static func walkable(terrain: SceneDef, p: Vector2) -> bool:
	if terrain == null:
		return true
	return absf(p.x) < terrain.play_half.x - 0.8 and absf(p.y) < terrain.play_half.y - 0.8 \
		and (not terrain.is_void(p) or terrain.on_bridge(p))


static func detour(body: CharacterBody3D, terrain: SceneDef, home: Vector2, target: Vector2) -> PackedVector2Array:
	var start := Vector2(body.global_position.x, body.global_position.z)
	var limit := maxf(EnemyAwareness.LEASH, start.distance_to(home))
	var best := Vector2i.ZERO
	var distance := start.distance_squared_to(target)
	var parent := {best: best}
	var pending: Array[Vector2i] = [best]
	var transform := body.global_transform
	var i := 0
	while i < pending.size() and i < LIMIT and distance > 0.16:
		var cell := pending[i]
		i += 1
		var at := start + Vector2(cell) * CELL
		transform.origin = Vector3(at.x, 0.03, at.y)
		for step: Vector2i in STEPS:
			var next := cell + step
			if parent.has(next):
				continue
			var p := start + Vector2(next) * CELL
			if home.distance_to(p) > limit or not walkable(terrain, p) or not walkable(terrain, at.lerp(p, 0.5)):
				continue
			if body.test_move(transform, Vector3(step.x, 0, step.y) * CELL):
				continue
			parent[next] = cell
			pending.append(next)
			if p.distance_squared_to(target) < distance:
				distance = p.distance_squared_to(target)
				best = next
	var path := PackedVector2Array()
	while best != Vector2i.ZERO:
		path.append(start + Vector2(best) * CELL)
		best = parent[best]
	path.reverse()
	return path
