extends SceneTree
## 產生潮汐軟泥的網格。圓頂、裙邊和浪冠先用距離場融成一整塊，再轉成三角形存檔，遊戲只讀 slime_body.res。
## godot --headless --path . --script res://tools/anime_mage/slime_shape.gd
## 頂點色 R＝離浪尖多近（擺動用）、G＝凹處有多開闊（1 是凸面）、B＝描線粗細。
const OUT := "res://tools/anime_mage/slime_body.res"
const CELL := .0150
const LO := Vector3(-.555,-.045,-.555)
const HI := Vector3(.555,.885,.555)
const LOBES := 9
## 三撮浪花：路徑點與半徑。中間那撮往身後捲，兩側往外翻，高低不對稱。
const CREST := [
	[[Vector3(.010,.455,.010),.150],[Vector3(.012,.560,-.005),.108],[Vector3(.006,.650,-.040),.072],
		[Vector3(-.006,.712,-.098),.046],[Vector3(-.018,.722,-.160),.026],[Vector3(-.024,.700,-.200),.011]],
	[[Vector3(-.110,.440,.030),.098],[Vector3(-.158,.530,.028),.068],[Vector3(-.204,.588,.010),.043],
		[Vector3(-.246,.604,-.018),.023],[Vector3(-.272,.592,-.038),.010]],
	[[Vector3(.128,.450,.025),.092],[Vector3(.170,.545,.018),.063],[Vector3(.208,.608,-.006),.040],
		[Vector3(.240,.634,-.040),.021],[Vector3(.258,.628,-.066),.009]],
]
var _tip := 0.
var _curl := []


static func _smin(a: float, b: float, k: float) -> float:
	var h := maxf(k-absf(a-b),0.)/k
	return minf(a,b)-h*h*k*.25


static func _smax(a: float, b: float, k: float) -> float:
	return -_smin(-a,-b,k)


static func _ellipsoid(p: Vector3, r: Vector3) -> float:
	var q := p/r
	var k0 := q.length()
	return -minf(r.x,r.y) if k0<.0001 else k0*(k0-1.)/(q/r).length()


func _distance(p: Vector3) -> float:
	# 下半寬、上半收的飽滿圓頂，前後比左右略淺。
	var d := _ellipsoid(p-Vector3(0,.185,0),Vector3(.402,.262,.388))
	d = _smin(d,_ellipsoid(p-Vector3(0,.292,-.004),Vector3(.312,.252,.302)),.16)
	if p.y<.20:
		# 裙邊攤在地上，一圈小波浪。
		var turn := cos(atan2(p.x,p.z)*LOBES)
		var ring := Vector2(Vector2(p.x,p.z*1.03).length()-(.412+.016*turn),(p.y-.040)*1.18)
		d = _smin(d,ring.length()-(.052+.007*turn),.060)
	_tip = 0.
	if p.y>.30:
		var best := 9.
		for i in _curl.size():
			var path: Array = _curl[i]
			var tuft := 9.
			for j in path.size()-1:
				var a: Vector3 = path[j][0]
				var ab: Vector3 = path[j+1][0]-a
				var t := clampf((p-a).dot(ab)/ab.length_squared(),0.,1.)
				var part := (p-a-ab*t).length()-lerpf(path[j][1],path[j+1][1],t)
				if part<tuft:
					tuft = part
					if part<best:
						best = part
						_tip = (j+t)/(path.size()-1)
			d = _smin(d,tuft,.050)
	return _smax(d,-p.y,.030)


func _slope(p: Vector3, e := .0035) -> Vector3:
	return Vector3(_distance(p+Vector3(e,0,0))-_distance(p-Vector3(e,0,0)),
			_distance(p+Vector3(0,e,0))-_distance(p-Vector3(0,e,0)),
			_distance(p+Vector3(0,0,e))-_distance(p-Vector3(0,0,e))).normalized()


## 路徑點之間補成曲線，浪花才不會一節一節的。
static func _smooth(path: Array) -> Array:
	const PARTS := 4
	var out := []
	for i in path.size()-1:
		var before: Array = path[maxi(i-1,0)]
		var after: Array = path[mini(i+2,path.size()-1)]
		for k in PARTS:
			var t := k/float(PARTS)
			out.append([(path[i][0] as Vector3).cubic_interpolate(path[i+1][0],before[0],after[0],t),
					cubic_interpolate(path[i][1],path[i+1][1],before[1],after[1],t)])
	out.append(path[-1])
	return out


func _init() -> void:
	var start := Time.get_ticks_msec()
	for path: Array in CREST: _curl.append(_smooth(path))
	var n := Vector3i(((HI-LO)/CELL).ceil())+Vector3i.ONE
	var grid := PackedFloat32Array()
	grid.resize(n.x*n.y*n.z)
	grid.fill(1.)
	# 先看每四格的中心，離表面遠的整塊略過。
	const BLOCK := 4
	var reach := CELL*BLOCK*.9
	for bz in range(0,n.z,BLOCK):
		for by in range(0,n.y,BLOCK):
			for bx in range(0,n.x,BLOCK):
				var mid := LO+(Vector3(bx,by,bz)+Vector3.ONE*(BLOCK-1)*.5)*CELL
				var d := _distance(mid)
				var far := absf(d)>reach
				for z in range(bz,mini(bz+BLOCK,n.z)):
					for y in range(by,mini(by+BLOCK,n.y)):
						for x in range(bx,mini(bx+BLOCK,n.x)):
							grid[x+n.x*(y+n.y*z)] = d if far else _distance(LO+Vector3(x,y,z)*CELL)
	var step := Vector3i(1,n.x,n.x*n.y)
	var index := {}
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var corner := PackedInt32Array()
	for k in 8: corner.append((k&1)*step.x+((k>>1)&1)*step.y+((k>>2)&1)*step.z)
	for z in n.z-1:
		for y in n.y-1:
			for x in n.x-1:
				var at := x+n.x*(y+n.y*z)
				var mask := 0
				for k in 8:
					if grid[at+corner[k]]<0.: mask |= 1<<k
				if mask==0 or mask==255: continue
				# 每格放一個點：各邊交點的平均，再沿坡度貼回曲面，輪廓才圓。
				var sum := Vector3.ZERO
				var count := 0
				for k in 8:
					for axis in 3:
						var other := k|(1<<axis)
						if other==k or ((mask>>k)&1)==((mask>>other)&1): continue
						var a := grid[at+corner[k]]
						var b := grid[at+corner[other]]
						var p := Vector3(k&1,(k>>1)&1,(k>>2)&1)
						p[axis] += a/(a-b)
						sum += p
						count += 1
				var point := LO+(Vector3(x,y,z)+sum/count)*CELL
				var normal := _slope(point)
				for i in 2: point -= normal*_distance(point)
				# 三渲二的明暗交界只看法線。浪花的小起伏會把交界切碎，取大一點的範圍抹平。
				normal = _slope(point,lerpf(.010,.030,smoothstep(.42,.54,point.y)))
				var open := clampf(_distance(point+_slope(point,.010)*.055)/.055,0.,1.)
				_distance(point)
				point.y = maxf(point.y,0.)
				index[at] = points.size()
				points.append(point)
				normals.append(normal)
				# 浪尖和貼地處的線收細，粗線才不會把小細節糊掉。
				var ink := lerpf(1.,.45,smoothstep(.45,1.,_tip))*lerpf(.55,1.,smoothstep(.0,.03,point.y))
				colors.append(Color(_tip if point.y>.44 else 0.,open,ink))
	var faces := PackedInt32Array()
	for z in range(1,n.z-1):
		for y in range(1,n.y-1):
			for x in range(1,n.x-1):
				var at := x+n.x*(y+n.y*z)
				for axis in 3:
					var inside := grid[at]<0.
					if inside==(grid[at+step[axis]]<0.): continue
					var u := step[(axis+1)%3]
					var v := step[(axis+2)%3]
					var quad := [index[at],index[at-u],index[at-u-v],index[at-v]]
					if inside: quad = [quad[0],quad[3],quad[2],quad[1]]
					for i: int in [0,1,2,0,2,3]: faces.append(quad[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	# 面向外才是正面。描線殼靠這個方向。
	var out := 0
	for i in range(0,faces.size(),3):
		var a := points[faces[i]]
		out += 1 if (points[faces[i+2]]-a).cross(points[faces[i+1]]-a).dot(normals[faces[i]])>=0. else -1
	assert(out>faces.size()*.32,"三角形方向不一致")
	var error := ResourceSaver.save(mesh,OUT,ResourceSaver.FLAG_COMPRESS)
	print("slime %d 頂點、%d 三角形、大小 %s、朝外 %d%%、%.1f 秒、%s" % [points.size(),faces.size()/3,mesh.get_aabb().size,
			roundi(100.*out/(faces.size()/3)),(Time.get_ticks_msec()-start)*.001,error_string(error)])
	quit(0 if error==OK else 1)
