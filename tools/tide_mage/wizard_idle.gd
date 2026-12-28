extends RefCounted
## 只控制森林試穿版的表演。與移動、瞄準、法術佇列、戰鬥亂數分開。
const Geo := preload("res://tools/tide_mage/mesh.gd")
enum Scene { FOREST, TOWN, BANK, BRIDGE, FIRE, ALTAR, COLD, HEAT, CAVE, RAIN }
const REST := 1.8
const DURATION := 5.3
const BONUS := 3.4

var scene := Scene.FOREST
var special := false
var elapsed := -REST
var head := Vector3.ZERO
var shoulders := Vector3.ZERO
var hips := Vector3.ZERO
var gaze := Vector2.ZERO
var left := Vector3.ZERO
var reach := 0.
var palm := 0.
var wave := 0.
var grip := Vector3.ZERO
var angle := Vector2.ZERO
var squint := 0.
var accent := 0.
var _side := 1.
var _blend := 0.
var _misses := 0
var _last_bonus := false
var _rng := RandomNumberGenerator.new()
var _world_id := 0
var _star := Node3D.new()
var _shine := 0.


func build(hero: Node3D) -> void:
	_rng.randomize()
	_star.name = "IdleWisp"
	_star.hide()
	hero.add_child(_star)
	var light := Geo.new(_star,"glow")
	_spark(light,Vector3.ZERO,.093)
	for i in 3:
		var a := i*TAU/3.
		_spark(light,Vector3(.126*cos(a),.047*sin(a),.13*sin(a)),.016+.006*i)
	light.finish()


func _spark(light: Geo, center: Vector3, size: float) -> void:
	for i in 8:
		var a := TAU*i/8.
		var b := a+TAU/8.
		var p := Vector3(cos(a)*.70,sin(a),0.)*size*(1. if i%2==0 else .30)
		var q := Vector3(cos(b)*.70,sin(b),0.)*size*(.30 if i%2==0 else 1.)
		for side: float in [-1.,1.]:
			light.tri(center+p,center+q,center+Vector3.BACK*size*side*.29,
					Color("fff4aa") if i%2==0 else Color("ffae36"))


# 僅在選動作時讀取場景資料，換區後不保留舊的世界節點。
func _choose(world: GameWorld, sky: TimeOfDay, player: Player) -> Scene:
	var map := world.def
	var p := Vector2(player.position.x,player.position.z)
	var nearest := Vector2.INF
	for at: Vector2 in map.element_altars.values():
		if p.distance_squared_to(at)<nearest.length_squared(): nearest = at-p
	if nearest.length_squared()<2.1*2.1:
		_face_nearby(player,nearest)
		return Scene.ALTAR
	nearest = Vector2.INF
	for flame in world.fires:
		var diff := Vector2(flame.x,flame.z)-p
		if diff.length_squared()<nearest.length_squared(): nearest = diff
	if nearest.length_squared()<2.6*2.6:
		_face_nearby(player,nearest)
		return Scene.FIRE
	if map.on_bridge(p): return Scene.BRIDGE
	if map.outer_ground and sky.weather=="rain":
		return Scene.COLD if sky.is_snowing() else Scene.RAIN
	if map.in_pond(p,1.8) or (map.id in ["forest","falls"] and map.near_void(p,1.8)):
		return Scene.BANK
	if map.river_side!=0 and absf(p.y-map.river_center())<=5.8: return Scene.BANK
	match map.id:
		"frost_pass","snow","frost_belfry": return Scene.COLD
		"lava_mine","ash_foundry": return Scene.HEAT
		"village","market","plaza","workshop","shadow_court","tavern","dye_quay": return Scene.TOWN
		"cavern_entry","root_hollow","sunken_crypt","dungeon","sewer","prism_vault": return Scene.CAVE
	return Scene.FOREST


func _face_nearby(player: Player, diff: Vector2) -> void:
	if diff.length_squared()>.01:
		_side = 1. if Vector2(player.aim_dir.z,-player.aim_dir.x).dot(diff)>0. else -1.


func reset() -> void:
	_blend = 0.
	elapsed = -REST
	special = false
	_star.hide()
	_sample(0.,0.)


func advance(dt: float, world: GameWorld, sky: TimeOfDay, player: Player, busy: bool) -> void:
	if _world_id!=world.get_instance_id():
		_world_id = world.get_instance_id()
		reset()
	if busy or (_blend>0. and _blend<1.):
		# 中斷時只淡出當前姿勢，不倒播整串動作。
		if _blend>0.:
			_blend = maxf(0.,_blend-dt*8.)
			_sample(elapsed,smoothstep(0.,1.,_blend))
		if _blend==0.: elapsed = -REST
		return
	elapsed += dt
	if elapsed<0.: return
	if _blend==0.:
		_side = -1. if _rng.randf()<.5 else 1.
		scene = _choose(world,sky,player)
		special = not _last_bonus and (_misses>=2 or _rng.randf()<.26)
		_blend = 1.
	_sample(elapsed,1.)
	if elapsed>=DURATION+(BONUS if special else 0.):
		_last_bonus = special
		_misses = 0 if special else _misses+1
		reset()
		elapsed -= _rng.randf_range(.35,1.65)


func _pulse(t: float, start: float, rise: float, fall: float, end: float) -> float:
	return smoothstep(start,rise,t)*(1.-smoothstep(fall,end,t))


# 每串先換重心、環顧，接著對附近景物做出反應，再回到放鬆的站姿。
func _sample(t: float, amount: float) -> void:
	var check := amount*_pulse(t,.37,1.03,1.22,2.18)
	var shift := amount*_pulse(t,.04,.95,4.25,5.28)
	var look := amount*_pulse(t,1.44,2.23,3.79,4.87)
	var act := amount*_pulse(t,1.82,2.64,3.65,4.68)
	var extra := amount*_pulse(t,4.95,5.85,7.79,8.67) if special else 0.
	_shine = amount*_pulse(t,5.78,6.30,7.36,7.95) if special else 0.
	hips = Vector3(.036*_side,-.018,-.012)*shift
	shoulders = Vector3(.024,-.12*_side,.05*_side)*check
	head = Vector3(.068,-.33*_side,.054*_side)*check
	gaze = Vector2(-.09*_side,-.02)*check
	grip = Vector3(-.012,-.088,-.036)*shift
	angle = Vector2(-.115,.045)*shift
	reach = act
	palm = 0.
	wave = 0.
	squint = 0.
	accent = 0.
	var beat := sin(5.6*(t-2.55))
	match scene:
		Scene.FIRE:
			head += Vector3(.31,.33*_side,-.05)*look
			shoulders += Vector3(.16,.18*_side,.025)*act
			gaze += Vector2(.05*_side,-.096)*look
			left = Vector3(.31+.063*beat,.02,.49)
			squint = .24*act
		Scene.BRIDGE,Scene.BANK:
			var lean := .24 if scene==Scene.BRIDGE else .13
			head += Vector3(.38,.44*_side,.10*_side)*look
			shoulders += Vector3(lean,.19*_side,-.063*_side)*act
			hips.z -= .056*act
			gaze += Vector2(.085*_side,-.095)*look
			left = Vector3(.47,-.13,.19) if scene==Scene.BRIDGE else Vector3(.30,-.05,.426)
			angle.x += .37*act
		Scene.TOWN:
			head += Vector3(.012+.052*beat,.37,.085)*look
			shoulders.y += .17*act
			left = Vector3(.485+.097*sin(9.*t),.438,.268)
			wave = act
			# 招呼時短暫笑瞇眼。收手或被移動打斷時，跟著動作權重退回。
			squint = amount*_pulse(t,2.64,2.79,2.97,3.19)
			accent = .55*look
		Scene.RAIN,Scene.FOREST:
			# 伸手接雨，或仰望樹梢，目光回到掌心。
			var up := 1.-smoothstep(2.77,3.51,t)
			head += Vector3(lerpf(.21,-.31,up),.38,.096)*look
			gaze += Vector2(.045,lerpf(-.09,.07,up))*look
			shoulders += Vector3(-.045*up,.15,.04)*act
			left = Vector3(.422,.116+.13*up,.40) if scene==Scene.RAIN else Vector3(.315,.522,.205)
			palm = act if scene==Scene.RAIN else 0.
			accent = .66*look*up
		Scene.COLD:
			shoulders += Vector3(.14,-.15,.036*sin(t*20.))*act
			head += Vector3(.19,-.20,-.10)*look
			left = Vector3(-.092,.22,.194)
			grip += Vector3(.084,.161,-.036)*act
			squint = .52*act
		Scene.HEAT:
			head += Vector3(-.127,.18,-.156)*look
			shoulders.z += .097*act
			left = Vector3(.282,.41,.209+.080*sin(t*9.))
			squint = .34*act
		Scene.ALTAR:
			head += Vector3(.214,.37*_side,0.)*look
			shoulders += Vector3(.106,.20*_side,0.)*act
			grip += Vector3(.053,.212,.051)*act
			angle += Vector2(.40,-.072)*act
			left = Vector3(.025,.206,.192)
			squint = amount*_pulse(t,2.56,2.82,3.44,3.77)
		Scene.CAVE:
			head += Vector3(-.132,-.439,.068)*look
			grip += Vector3(.046,.245,.10)*act
			angle += Vector2(.27,-.14)*act
			shoulders.y -= .14*act
			left = Vector3(.36,-.14,-.13)
	if extra>0.:
		# 指尖浮出一顆琥珀星，跟著星光抬眼，看它散去再收手。
		reach = extra
		palm = extra
		left = Vector3(.37,.13+.063*_shine,.406)
		head += Vector3(.34-.26*_shine,.62,-.082)*extra
		gaze += Vector2(.176,-.131+.092*_shine)*extra
		shoulders += Vector3(-.056,.145,-.055)*extra
		grip.y -= .095*extra
		angle.x -= .085*extra
		accent = .92*_shine


# 四芒星跟隨手掌，不發出施法訊號，不產生碰撞或額外光源。
func finish(hero: Node3D) -> void:
	_star.visible = _shine>.001
	if not _star.visible: return
	var hand: Node3D = hero.j.hand_l
	_star.position = hero.to_local(hand.global_position)+Vector3(0,.10+.174*_shine+.028*sin(elapsed*6.),.048)
	_star.scale = Vector3.ONE*(_shine*(1.+.085*sin(elapsed*8.)))
	_star.rotation = Vector3(.08,elapsed*2.3,.24*sin(elapsed*4.))
