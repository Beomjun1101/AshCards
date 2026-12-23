extends Node3D

const Maps = preload("res://outer_maps.gd")
const Terrain = preload("res://district_terrain.gd")

# Each reach is (last row, west cell, east cell), inclusive. The dry street
# surface, the embankments and movement queries all use this same outline.
const REACHES := [
	Vector3i(3,23,27), Vector3i(6,24,28), Vector3i(11,25,29),
	Vector3i(13,25,30), Vector3i(15,24,29), Vector3i(17,23,28),
	Vector3i(19,22,27), Vector3i(24,22,28), Vector3i(28,23,28),
	Vector3i(31,24,29), Vector3i(36,25,29), Vector3i(39,24,28),
	Vector3i(43,23,27)
]
const CROSSINGS := [8,9,21,22,23,34,35]
const WATER := -0.405
const STONE := Color("#8d897e")
const CAP := Color("#afaa97")
const DARK := Color("#423939")
const IRON := Color("#464952")
const BEAM := Color("#694937")
const OAK := Color("#996849")
const ROPE := Color("#baa070")
const TILE := Color("#4b4a57")
const RED := Color("#933c36")
const MOSS := Color("#536352")
const WATER_TAG := -7.0
const DECK_TAG := -8.0
var surface := SurfaceTool.new()
var material: ShaderMaterial
var wheel: MeshInstance3D
var rng := RandomNumberGenerator.new()
var district := 0
var water := {}
var decks := {}
var centers: Array[Vector2] = []


func configure(chapter: int) -> void:
	district = chapter
	water.clear()
	decks.clear()
	centers.clear()
	if chapter==0:
		centers.assign([Vector2(26.5,8.5),Vector2(26.5,22.5),Vector2(26.5,35.5)])
		return
	var plan: Array = Maps.PLANS[district]
	for y in plan.size():
		var row: String = plan[y]
		for x in row.length():
			if row[x]=="~":
				water[Vector2i(x,y)] = true
	for span: Rect2i in Terrain.SPANS[district]:
		centers.append(Vector2(span.position)+Vector2(span.size)*0.5)
		for y in range(span.position.y,span.end.y):
			for x in range(span.position.x,span.end.x):
				decks[Vector2i(x,y)] = true


func crossings() -> Array[Vector2]:
	return centers


func is_wood(cell: Vector2i) -> bool:
	if district==0:
		return is_bridge(cell) and absf(cell.y-22.5)>4.0
	return district in [1,3] and decks.has(cell)


func river_bounds(y: int) -> Vector2i:
	for reach in REACHES:
		if y <= reach.x:
			return Vector2i(reach.y,reach.z)
	return Vector2i(23,27)


func is_bridge(cell: Vector2i) -> bool:
	if district>0:
		return decks.has(cell)
	if cell.y not in CROSSINGS:
		return false
	var span := river_bounds(cell.y)
	return cell.x >= span.x and cell.x <= span.y


func is_water(cell: Vector2i) -> bool:
	if district>0:
		return water.has(cell)
	if cell.x < 22 or cell.x > 30 or cell.y < 0 or cell.y > 43:
		return false
	var span := river_bounds(cell.y)
	return cell.x >= span.x and cell.x <= span.y and not is_bridge(cell)


func _start() -> void:
	surface.clear()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)


func _finish(label: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = surface.commit()
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.material_override = material
	add_child(part)
	return part


func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, tag := -1.0) -> void:
	surface.set_color(color)
	surface.set_normal((b-a).cross(c-a).normalized())
	surface.set_uv(Vector2(tag,0))
	surface.add_vertex(a)
	surface.add_vertex(c)
	surface.add_vertex(b)
	if d != c:
		surface.add_vertex(a)
		surface.add_vertex(d)
		surface.add_vertex(c)


func _flat(x0: float, x1: float, y: float, z0: float, z1: float, color: Color, tag := -1.0) -> void:
	_face(Vector3(x0,y,z0),Vector3(x0,y,z1),Vector3(x1,y,z1),Vector3(x1,y,z0),color,tag)


func _box(center: Vector3, size: Vector3, color: Color) -> void:
	var a := center-size*0.5
	var b := a+Vector3.BACK*size.z
	var c := b+Vector3.RIGHT*size.x
	var d := a+Vector3.RIGHT*size.x
	var h := Vector3.UP*size.y
	_face(a+h,b+h,c+h,d+h,color.lightened(0.055))
	_face(a,b,b+h,a+h,color)
	_face(b,c,c+h,b+h,color)
	_face(c,d,d+h,c+h,color)
	_face(d,a,a+h,d+h,color)
	if a.y > 0.2:
		_face(a,d,c,b,color.darkened(0.31))


# Squared beams along arbitrary axes. Closed ends are buried in the joints.
func _bar(a: Vector3, b: Vector3, radius: float, color: Color) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.UP if absf(axis.y)<0.95 else Vector3.RIGHT).normalized()*radius
	var v := axis.cross(u)
	_face(a+u+v,a-u+v,b-u+v,b+u+v,color)
	_face(a-u+v,a-u-v,b-u-v,b-u+v,color.darkened(0.08))
	_face(a-u-v,a+u-v,b+u-v,b-u-v,color)
	_face(a+u-v,a+u+v,b+u+v,b+u-v,color.lightened(0.06))


func ground_mesh(size: Vector2i) -> ArrayMesh:
	_start()
	if district>0:
		# Draw only dry runs. The deck or liquid mesh occupies the gap.
		for y in size.y:
			var left := -1
			for x in size.x+1:
				var cell := Vector2i(x,y)
				var dry := x<size.x and not water.has(cell) and not decks.has(cell)
				if dry and left<0:
					left = x
				elif not dry and left>=0:
					_flat(left,x,0,y,y+1,Color.WHITE)
					left = -1
		return surface.commit()
	var z := 0
	for reach in REACHES:
		if z >= size.y:
			break
		var end := mini(size.y,reach.x+1)
		_flat(0,mini(reach.y,size.x),0,z,end,Color.WHITE)
		if reach.z+1 < size.x:
			_flat(reach.z+1,size.x,0,z,end,Color.WHITE)
		z = end
	return surface.commit()


func build(world: Node, street: ShaderMaterial) -> void:
	material = street
	rng.seed = 7319+district
	if district>0:
		Terrain.new().build(self)
		return
	_start()
	var z := 0
	var previous := river_bounds(0)
	for reach in REACHES:
		if z >= world.MAP_SIZE.y:
			break
		var end := mini(world.MAP_SIZE.y,reach.x+1)
		_flat(reach.y,reach.z+1,WATER,z,end,Color("#29404b"),WATER_TAG)
		_bank(Vector2(reach.y,z),Vector2(reach.y,end))
		_bank(Vector2(reach.z+1,z),Vector2(reach.z+1,end))
		if previous.x != reach.y:
			_bank(Vector2(previous.x,z),Vector2(reach.y,z))
		if previous.y != reach.z:
			_bank(Vector2(previous.y+1,z),Vector2(reach.z+1,z))
		z = end
		previous = Vector2i(reach.y,reach.z)
	_finish("River")
	_start()
	_covered_bridge()
	_finish("CoveredBridge")
	_start()
	_stone_bridge()
	_finish("MarketBridge")
	_start()
	_rope_bridge()
	_finish("FerryLanding")
	_start()
	_skiff(30.52,12.96)
	_skiff(25.47,33.03)
	_skiff(23.49,26.35)
	_ruin(28.84,29.7)
	_finish("Quayside")
	_mill()


func _bank(a: Vector2, b: Vector2) -> void:
	var horizontal := is_equal_approx(a.y,b.y)
	var distance := a.distance_to(b)
	var side := Vector3.BACK if horizontal else Vector3.RIGHT
	var p := Vector3(a.x,0,a.y)
	var q := Vector3(b.x,0,b.y)
	_face(p,q,q+Vector3.DOWN*0.45,p+Vector3.DOWN*0.45,IRON)
	var count := ceili(distance*2)
	for i in count:
		var at := p.lerp(q,(i+0.5)/count)
		var edge := Vector3(distance/count-0.006,0.095,0.145)
		if horizontal:
			edge = Vector3(edge.z,edge.y,edge.x)
		_box(at+Vector3.DOWN*0.04,edge,STONE.lightened(rng.randf_range(0.0,0.15)))
		if i%3 == 1:
			_box(at+Vector3.DOWN*0.239,Vector3(0.111,0.381,0.111),MOSS)
		if horizontal or floori(at.z) in CROSSINGS or i%3!=0:
			continue
		var inward := side*(1.0 if a.x < 26 else -1.0)
		var root := at+inward*0.17+Vector3.UP*WATER
		for j in 8:
			var blade := root + Vector3(rng.randf_range(-0.07,0.07),0,rng.randf_range(-0.16,0.16))
			var tip := blade+Vector3(rng.randf_range(-0.09,0.09),rng.randf_range(0.26,0.64),rng.randf_range(-0.08,0.08))
			var delta := Vector3.RIGHT.rotated(Vector3.UP,j)*0.018
			_face(blade-delta,blade+delta,tip,tip,Color("#96815c") if j%3==0 else MOSS)


func _planks(z: float, count: int, worn: bool) -> void:
	var dx := 5.0/count
	for i in count:
		var lift := rng.randf_range(0.0,0.016) if worn else 0.0
		var end := rng.randf_range(-0.08,0.055) if worn else 0.0
		var tone := OAK.darkened(rng.randf_range(0.03,0.33))
		_box(Vector3(25+(i+0.5)*dx,-0.024+lift,z+end),Vector3(dx-0.006,0.065,2.12),tone)
		for sign in [-1,1]:
			_flat(25+(i+0.42)*dx,25+(i+0.59)*dx,0.01+lift,z+sign*0.84-0.011,z+sign*0.84+0.011,IRON)


func _covered_bridge() -> void:
	_planks(9.0,36,false)
	for sign in [-1,1]:
		var z: float = 9.0+sign*1.044
		_box(Vector3(27.5,-0.115,z),Vector3(5,0.162,0.156),DARK)
		for level in [0.132,0.33,1.04]:
			_box(Vector3(27.5,level,z),Vector3(5,0.059,0.063),OAK)
		# Alternating rows of weathered shingles and an exposed timber ridge.
		for row in 6:
			var t := row/6.0
			var a := Vector3(24.85,1.7-t*0.65,9.0+sign*t*1.28)
			var b := a+Vector3(0,-0.65/6,sign*1.28/6)
			var end := Vector3.RIGHT*5.3
			_face(a,a+end,b+end,b,TILE.lightened((row%2)*0.065))
		for i in 6:
			var x := 25.06 + i*0.976
			_box(Vector3(x,0.363,z),Vector3(0.118,1.57,0.115),BEAM)
			_box(Vector3(x,0.173,z),Vector3(0.136,0.057,0.129),IRON)
			_box(Vector3(x,0.983,z),Vector3(0.169,0.065,0.154),OAK)
			_bar(Vector3(x,1.006,z),Vector3(x,1.607,9),0.047,OAK)
			if i < 5:
				_bar(Vector3(x,0.644,z),Vector3(x+0.356,1.023,z),0.036,BEAM)
				_bar(Vector3(x+0.976,0.644,z),Vector3(x+0.62,1.023,z),0.036,BEAM)
	_box(Vector3(27.5,1.68,9),Vector3(5.38,0.089,0.12),BEAM)
	for x in [25.062,29.938]:
		_box(Vector3(x,1.044,9),Vector3(0.149,0.114,2.49),OAK)
		_box(Vector3(x,1.306,9),Vector3(0.09,0.454,0.128),BEAM)
		for side in [-1,1]:
			var z: float = 9+side*0.94
			_bar(Vector3(x,0.739,z),Vector3(x,1.03,z-side*0.374),0.042,BEAM)
			_box(Vector3(x,0.834,z-side*0.324),Vector3(0.028,0.346,0.171),RED)
			_box(Vector3(x,0.704,z-side*0.324),Vector3(0.031,0.029,0.174),ROPE)


func _stone_bridge() -> void:
	_flat(22,29,0.009,21,24,STONE,DECK_TAG)
	for sign in [-1,1]:
		var z: float = 22.5+sign*1.563
		_box(Vector3(25.5,-0.029,z),Vector3(7,0.069,0.226),STONE)
		# Three segmental arches between broad piers below street level.
		for arch in 3:
			var mid := 22+(arch+0.5)*7.0/3
			for i in 10:
				var a := Vector3(mid+cos(PI*i/10)*1.066,WATER+sin(PI*i/10)*0.319,z+0.102*sign)
				var b := Vector3(mid+cos(PI*(i+1)/10)*1.066,WATER+sin(PI*(i+1)/10)*0.319,z+0.102*sign)
				_face(a,b,Vector3(b.x,-0.052,b.z),Vector3(a.x,-0.052,a.z),STONE.darkened(0.22))
				_bar(a,b,0.035,CAP.darkened((i%2)*0.17))
		for i in 4:
			var x := 22+i*7.0/3
			_box(Vector3(x,-0.19,z),Vector3(0.233,0.45,0.325),STONE)
			if i in [1,2]:
				var tip := Vector3(x,0,z+sign*0.501)
				for d in [-1,1]:
					var p := Vector3(x+d*0.128,0,z+sign*0.115)
					_face(p,tip,tip+Vector3.DOWN*0.42,p+Vector3.DOWN*0.42,STONE)
					_face(p,Vector3(x,0.171,z),tip,tip,CAP)
		for i in 14:
			var x := 22+i*0.5+0.25
			var h := 0.213 if i in [5,6,7,8] else 0.312
			_box(Vector3(x,h*0.5,z),Vector3(0.497,h,0.152),STONE.darkened((i%3)*0.053))
			_box(Vector3(x,h+0.017,z),Vector3(0.498,0.034,0.189),CAP)
		for i in 7:
			var x := 22.5+i
			_box(Vector3(x,0.215,z),Vector3(0.141,0.428,0.196),STONE)
			_box(Vector3(x,0.443,z),Vector3(0.172,0.049,0.225),CAP)
			if i in [1,5]:
				_box(Vector3(x,0.734,z),Vector3(0.029,1.33,0.029),IRON)
				_box(Vector3(x,1.384,z),Vector3(0.379,0.024,0.043),IRON)
				_box(Vector3(x,1.087,z),Vector3(0.296,0.553,0.018),RED)
				_box(Vector3(x,1.125,z),Vector3(0.044,0.354,0.027),ROPE)
				_box(Vector3(x,1.176,z),Vector3(0.184,0.036,0.032),ROPE)
		# Stone gateposts bookend the main trade crossing.
		for x in [22.216,28.784]:
			_box(Vector3(x,0.804,z),Vector3(0.351,1.61,0.307),STONE)
			for h in [0.46,1.194,1.612]:
				_box(Vector3(x,h,z),Vector3(0.392,0.064,0.365),CAP)
			for dx in [-0.129,0.129]:
				_box(Vector3(x+dx,1.701,z),Vector3(0.112,0.124,0.346),STONE)
			_box(Vector3(x,1.001,z-sign*0.156),Vector3(0.072,0.242,0.015),DARK)
	for x in [22.216,28.784]:
		for i in 18:
			var a := Vector3(x,0.895+0.582*sin(PI*i/18),22.5+1.464*cos(PI*i/18))
			var b := Vector3(x,0.895+0.582*sin(PI*(i+1)/18),22.5+1.464*cos(PI*(i+1)/18))
			_bar(a,b,0.097,CAP if i%3==0 else STONE)


func _rope_bridge() -> void:
	_planks(35.0,28,true)
	for sign in [-1,1]:
		var z: float = 35.0+sign*1.044
		_box(Vector3(27.5,-0.116,z),Vector3(5.04,0.169,0.131),BEAM)
		for i in 5:
			var x := 25.06+i*1.22
			_box(Vector3(x,0.012,z),Vector3(0.119,0.867,0.129),BEAM)
			for y in [0.324,0.366]:
				_box(Vector3(x,y,z),Vector3(0.137,0.029,0.14),ROPE)
			if i==4:
				continue
			for j in 6:
				var a := Vector3(x+1.22*j/6,0.35-0.146*sin(PI*j/6),z)
				var b := Vector3(x+1.22*(j+1)/6,0.35-0.146*sin(PI*(j+1)/6),z)
				_bar(a,b,0.014,ROPE)
			_box(Vector3(x+0.61,-0.223,z),Vector3(0.96,0.19,0.33),OAK)
			for offset in [0.331,0.885]:
				_box(Vector3(x+offset,-0.226,z),Vector3(0.062,0.201,0.339),IRON)


func _skiff(x: float, z: float) -> void:
	var hub := Vector3(x,WATER,z)
	_flat(x-0.197,x+0.197,WATER+0.034,z-0.526,z+0.526,DARK)
	for side in [-1,1]:
		for i in 8:
			var a := PI*i/8
			var b := PI*(i+1)/8
			var p := hub+Vector3(side*0.263*sin(a),0.18+0.089*pow(cos(a),4),0.844*cos(a))
			var q := hub+Vector3(side*0.263*sin(b),0.18+0.089*pow(cos(b),4),0.844*cos(b))
			var keel_a := hub+Vector3(side*0.191*sin(a),-0.041,0.642*cos(a))
			var keel_b := hub+Vector3(side*0.191*sin(b),-0.041,0.642*cos(b))
			_face(p,q,keel_b,keel_a,BEAM.lightened(0.04*(i%3)))
			_bar(p,q,0.023,OAK)
	for i in [-1,0,1]:
		_box(hub+Vector3(0,0.141,i*0.315),Vector3(0.432,0.037,0.137),OAK)
	_bar(hub+Vector3(-0.231,0.19,-0.451),hub+Vector3(0.261,0.217,0.541),0.019,ROPE)
	var post := hub+Vector3(0.329 if x>26 else -0.329,0.313,0.607)
	_box(post,Vector3(0.076,0.651,0.076),BEAM)
	_bar(post+Vector3.UP*0.23,hub+Vector3(0,0.274,0.841),0.009,ROPE)


func _ruin(x: float, z: float) -> void:
	var foot := Vector3(x,WATER,z)
	for i in 12:
		var a := Vector3.BACK.rotated(Vector3.UP,TAU*i/12)
		var b := Vector3.BACK.rotated(Vector3.UP,TAU*(i+1)/12)
		var layers := 9 if i in [0,1,2,3,11] else 4
		for j in layers+i%3:
			var p := foot+Vector3.UP*(0.158*j+0.076)
			_bar(p+a*0.574,p+b*0.574,0.077,STONE.darkened(rng.randf_range(0.13,0.46)))
		if i%2:
			_bar(foot+a*0.627,foot+a*0.644+Vector3.UP*0.859,0.105,MOSS)


func _mill() -> void:
	# A half-timbered mill on the western quay, with a rotating undershot wheel.
	var pivot := Vector3(23.731,0.186,17.52)
	_start()
	_box(Vector3(23.213,0.378,17),Vector3(0.425,1.592,1.493),Color("#a28d72"))
	for z in [16.31,17.0,17.69]:
		_box(Vector3(23.428,0.45,z),Vector3(0.087,1.65,0.087),BEAM)
	for y in [0.054,0.592,1.161]:
		_box(Vector3(23.437,y,17),Vector3(0.093,0.07,1.59),BEAM)
	for d in [-1,1]:
		var ridge := Vector3(23.001,1.668,17)
		var end := Vector3(23.001,1.145,17+d*0.875)
		_face(ridge,end,end+Vector3.RIGHT*0.738,ridge+Vector3.RIGHT*0.738,TILE)
		_bar(ridge+Vector3.RIGHT*0.738,end+Vector3.RIGHT*0.738,0.037,BEAM)
		_bar(Vector3(23.492,0.601,17),Vector3(23.492,1.152,17+d*0.609),0.039,OAK)
	# The wheel is seen in profile from the quay. The flour hatch faces land.
	_box(Vector3(23.567,0.186,pivot.z),Vector3(1.016,0.131,0.131),IRON)
	for z in [16.31,17.0,17.69]:
		_box(Vector3(23.008,0.568,z),Vector3(0.082,1.164,0.089),BEAM)
	for h in [0.105,0.802,1.122]:
		_box(Vector3(23.004,h,17),Vector3(0.086,0.083,1.549),BEAM)
	_box(Vector3(22.998,0.509,16.661),Vector3(0.019,0.442,0.477),DARK)
	_box(Vector3(22.984,0.273,16.661),Vector3(0.136,0.052,0.546),OAK)
	for i in 5:
		_box(Vector3(22.982,0.502,16.451+i*0.108),Vector3(0.034,0.419,0.016),IRON)
	_box(Vector3(23,0.381,17.313),Vector3(0.025,0.736,0.428),BEAM)
	for i in 7:
		_box(Vector3(22.986,0.375,17.123+i*0.063),Vector3(0.01,0.711,0.053),OAK.darkened((i%3)*0.08))
	_bar(Vector3(22.967,0.178,17.141),Vector3(22.967,0.662,17.49),0.025,BEAM)
	_box(Vector3(22.962,0.369,17.422),Vector3(0.024,0.053,0.038),ROPE)
	_finish("RiversideMill")
	_start()
	for i in 16:
		var a := Vector3.UP.rotated(Vector3.RIGHT,TAU*i/16)
		var b := Vector3.UP.rotated(Vector3.RIGHT,TAU*(i+1)/16)
		for d in [-1,1]:
			var rim: Vector3 = Vector3.RIGHT*d*0.148
			_bar(rim+a*0.603,rim+b*0.603,0.034,OAK)
			if i%2==0:
				_bar(rim,rim+a*0.592,0.028,BEAM)
		var edge := Vector3.RIGHT*0.174
		_face(a*0.519-edge,a*0.519+edge,a*0.681+edge,a*0.681-edge,OAK)
	_box(Vector3.ZERO,Vector3(0.376,0.172,0.172),BEAM)
	wheel = _finish("MillWheel")
	wheel.position = pivot


func _process(delta: float) -> void:
	if wheel != null:
		wheel.rotate_x(0.213*delta)
