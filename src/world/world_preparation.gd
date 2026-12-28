extends RefCounted
## 一次只準備一個鄰區。節點與 GPU 上傳分幀留在主執行緒，取樣和頂點運算只讀私有資料。
## 完成前不進 SceneTree，避免下個區域的碰撞、敵人、反射與燈光提早生效。

enum Stage { START, BUILD, AMBIENT, EFFECTS, COLLECT, INSTALL, READY }
const BUDGET_USEC := 5000
# 已到路口或正在操作機關時，讓剩下的組裝多用一點時間。
const TRANSITION_USEC := 12000

var world: GameWorld
var effects: SpellFx
var palette := Mats.Palette.new()
var _routes: Dictionary
var _season: String
var _batching: bool
var _stage := Stage.START
var _steps: Array[Callable]
var _terrain: GameWorld.Terrain
var _batch: MeshBatcher
var _sampling := -1
var _merging := -1


func _init(id: String, season: String, routes: WorldRoutes, batching: bool, previous: GameWorld.Terrain) -> void:
	var def := Scenes.make(id, season, routes)
	world = GameWorld.new(def)
	_routes = routes.export_data()
	_season = season
	_batching = batching
	if previous and previous.id == id and previous.season == def.world_season:
		_terrain = previous


func matches(id: String, season: String, routes: WorldRoutes) -> bool:
	return world.def.id == id and _season == season and _routes == routes.export_data()


func finished() -> bool:
	return _stage == Stage.READY


func busy() -> bool:
	return (_sampling >= 0 and not WorkerThreadPool.is_task_completed(_sampling)) \
		or (_merging >= 0 and not WorkerThreadPool.is_group_task_completed(_merging))


func _join() -> void:
	if _sampling >= 0:
		WorkerThreadPool.wait_for_task_completion(_sampling)
	if _merging >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_merging)
	_sampling = -1
	_merging = -1


func discard() -> void:
	_join()
	if effects:
		effects.free()
	world.free()


func advance(crossing := false) -> void:
	if finished() or (_stage == Stage.INSTALL and busy()):
		return
	var current := Mats.active
	Mats.active = palette
	var deadline := Time.get_ticks_usec() + (TRANSITION_USEC if crossing else BUDGET_USEC)
	match _stage:
		Stage.START:
			_steps = world.construction_steps()
			_stage = Stage.BUILD
		Stage.BUILD:
			while not _steps.is_empty() and Time.get_ticks_usec() < deadline:
				_steps.pop_front().call()
			if _steps.is_empty():
				if not _terrain:
					_terrain = GameWorld.Terrain.new()
					_sampling = WorkerThreadPool.add_task(_terrain.sample.bind(world.def, world.flower_spots))
				_stage = Stage.AMBIENT
		Stage.AMBIENT:
			world.build_ambient()
			if _batching and world.shortcut:
				world.shortcut.batch_parts()
			_stage = Stage.EFFECTS
		Stage.EFFECTS:
			# 新區需獨立的粒子池，預先配置但不進樹，不繼承舊區法術。
			effects = SpellFx.new()
			if _batching:
				_batch = MeshBatcher.new(world, 64.0, true)
			_stage = Stage.COLLECT if _batch else Stage.INSTALL
		Stage.COLLECT:
			if _batch.collect(deadline):
				if _batch.batch_count() > 0:
					_merging = WorkerThreadPool.add_group_task(_batch.bake, _batch.batch_count(), 3)
				_stage = Stage.INSTALL
		Stage.INSTALL:
			_join()
			if not _batch or _batch.install(deadline):
				world.install_terrain(_terrain)
				_stage = Stage.READY
	Mats.active = current
