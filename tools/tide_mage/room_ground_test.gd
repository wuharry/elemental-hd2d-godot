extends SceneTree
## 試衣間翻滾時，每套裝備最低點到地面的距離。衣服、手腳、頭和帽子不能陷進地裡，圍巾尾和長髮可以稍微壓進去。
## godot --headless --path . --script res://tools/tide_mage/room_ground_test.gd
const Hero := preload("res://tools/tide_mage/hero.gd")
const STEPS := 50
const LOOSE := ["/Tail","/Mist","/Drift","/Pony"] # 圍巾尾、長髮、馬尾
const CUTS := [[0,0,0],[1,1,1],[2,0,2]] # 髮型、圍巾、靴子
var failed := 0


func _init() -> void:
	_run.call_deferred()


func _lowest(parts: Array, limit: float) -> float:
	var low := INF
	for entry: Array in parts:
		var part: MeshInstance3D = entry[0]
		var at := part.global_transform
		if (at*part.mesh.get_aabb()).position.y>minf(low,limit): continue
		var up := at.basis.transposed().y
		for v: Vector3 in entry[1]: low = minf(low,at.origin.y+v.dot(up))
	return low


func _run() -> void:
	var hero := Hero.new()
	hero.scale = Vector3.ONE*Hero.SIZE
	root.add_child(hero)
	for hat in 2:
		for coat in 3:
			for cut: Array in CUTS:
				hero.dress([cut[0],0,hat,coat,cut[1],cut[2],1,0])
				hero.pose(.3,0.,0.,0.,0.)
				var body := []
				var loose := []
				for part: MeshInstance3D in hero.find_children("*","MeshInstance3D",true,false):
					if not part.is_visible_in_tree() or not part.mesh is ArrayMesh or hero.wand.is_ancestor_of(part): continue
					var path := str(hero.get_path_to(part))
					var soft := LOOSE.any(func(tag: String) -> bool: return path.contains(tag))
					(loose if soft else body).append([part,part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]])
				var low := INF
				var high := -INF
				var cloth := INF
				for step in STEPS+1:
					hero.pose(.3+.0128*step,0.,0.,0.,step/float(STEPS))
					var y := _lowest(body,.3)
					low = minf(low,y)
					high = maxf(high,y)
					cloth = minf(cloth,_lowest(loose,0.))
				var label := "%s %s %s%s"%[Hero.CHOICES[0][cut[0]],Hero.CHOICES[3][coat],Hero.CHOICES[5][cut[2]]," 軍帽" if hat else ""]
				print("%s   %.0f .. %.0f mm%s"%[label,1000.*low,1000.*high,"" if cloth>=0. else "，布料和長髮 %.0f mm"%(1000.*cloth)])
				if low<-.014 or high>.046 or cloth<-.045:
					push_error("翻滾穿地或懸空 "+label)
					failed += 1
	hero.free()
	print("Room roll support: %s"%("PASS" if failed==0 else "FAIL %d"%failed))
	quit(int(failed>0))
