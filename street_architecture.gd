extends Node3D

# Build each facade once in local space. +Z faces the street. Measurements
# follow the pixel paintings, but only the plaster and glass are flat.
const STONE := Color("#888279")
const TRIM := Color("#b3a994")
const WOOD := Color("#594638")
const SLATE := Color("#454654")
const IRON := Color("#33353a")
const LEDGE := 0.96
const DOORS := [
	[5,48,13], [17,46,14], [31,47,12], [14,44,20], [9,47,12], [16,48,16],
	[32,45,13], [5,45,17], [], [12,42,25], []
]
const WINDOWS := [
	[[7,18,13,16],[27,18,13,16],[23,47,19,12]],
	[[8,18,12,14],[28,18,12,14]],
	[[4,19,10,15],[32,19,10,15],[18,17,12,17],[6,49,17,11]],
	[[8,17,14,17],[28,17,14,17]],
	[[8,17,8,17],[20,17,8,17],[32,17,8,17],[27,50,15,12]],
	[[14,16,20,19]],
	[[4,16,12,18],[18,16,12,18],[32,16,12,18],[3,45,26,18]],
	[[17,18,14,17],[28,45,12,15]], [[4,16,40,18]], [], []
]
const TRADES := [
	["빵집", "방앗간", "제과점"], ["선술집", "여관", "양조장"], ["대장간", "갑옷 공방", "검 제작소"],
	["상인 회관", "직물 길드", "환전소"], ["약방", "연금술 공방", "약초상"], ["경비초소", "서고", "파수대"],
	["포목점", "과일 노점", "염색소"], ["목조 주택", "목수의 집", "통 제조소"], ["철문", "창고", "성문"],
	["교회", "종탑", "예배당"], ["주랑 시장", "항아리 상점", "도예 공방"]
]
const BANNERS := [Color("#973e34"), Color("#366467"), Color("#80532e")]
const PALE := Color("#d4b675")
const OAK := Color("#76503b")
const CHARCOAL := Color("#201d21")
const PLASTER := Color("#b3a383")
var trades := {}
var variation := 0
var surfaces := SurfaceTool.new()
var vertex_count := 0
var kind := 0
var height := 0.0
var face_count := 0
var lower := 0.0
var entrance := Node3D.new()
var sections: Array[MultiMeshInstance3D] = []


func trade_at(cell: Vector2i) -> String:
	return trades.get(cell, "")


func build(world: Node2D, heights: Array, material: ShaderMaterial) -> void:
	var groups := {}
	for y in world.MAP_SIZE.y:
		for x in world.MAP_SIZE.x:
			var cell := Vector2i(x, y)
			var style: int = world._cell(cell)
			if not style:
				continue
			var box: Rect2 = world._footprint(cell)
			var lot := absi(hash(cell))
			var detail := lot % 3
			trades[cell] = TRADES[style - 1][detail]
			for dir in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
				if world._cell(cell + dir) != 0:
					continue
				var normal := Vector3(dir.x, 0, dir.y)
				var right := Vector3.UP.cross(normal)
				var center := Vector3(x + 0.5, 0, y + 0.5) + normal * 0.5
				var base := Vector3(box.get_center().x, 0, box.get_center().y)
				var width := box.size.y if dir.x else box.size.x
				var setback := (center - base).dot(normal) - (box.size.x if dir.x else box.size.y) * 0.5
				var shift := (base - center).dot(right)
				# Mirror the carpentry and vary floor pitch independently of shop type.
				var flip := -1.0 if (lot & 4) else 1.0
				var rise := 0.97 + (lot >> 5) % 9 * 0.013
				var key := Vector4i(style + 100 * detail, roundi(setback * 100), roundi(width * 100), roundi(shift * flip * 200))
				# Leave the vault arch clear of the usual stalls and hanging signs.
				if cell==world.hall.facade and Vector2(dir)==world.hall.normal:
					key.x = 206  # plain masonry, variation 2
				if not groups.has(key):
					groups[key] = []
				groups[key].append(Transform3D(Basis(right * flip, Vector3.UP * rise, normal), center))
				face_count += 1
	for key: Vector4i in groups:
		kind = key.x % 100
		variation = key.x / 100
		height = heights[kind - 1]
		_begin()
		lower = -key.y / 100.0
		_front(key.z / 100.0, key.w / 200.0)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = surfaces.commit()
		batch.instance_count = groups[key].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i, groups[key][i])
		var part := MultiMeshInstance3D.new()
		part.multimesh = batch
		part.material_override = material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
		sections.append(part)
	_exit_marker(world.EXIT, material)


func _begin() -> void:
	surfaces.clear()
	surfaces.begin(Mesh.PRIMITIVE_TRIANGLES)
	vertex_count = 0


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color,
		uv := Rect2(-1, 0, 0, 0)) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var start := vertex_count
	vertex_count += 4
	surfaces.set_normal(normal)
	surfaces.set_color(color)
	surfaces.set_uv(uv.position)
	surfaces.add_vertex(a)
	surfaces.set_uv(Vector2(uv.end.x, uv.position.y))
	surfaces.add_vertex(b)
	surfaces.set_uv(uv.end)
	surfaces.add_vertex(c)
	surfaces.set_uv(Vector2(uv.position.x, uv.end.y))
	surfaces.add_vertex(d)
	surfaces.add_index(start)
	surfaces.add_index(start+2)
	surfaces.add_index(start+1)
	surfaces.add_index(start)
	surfaces.add_index(start+3)
	surfaces.add_index(start+2)


# Extrude an arbitrary four-sided contour. The back is embedded in masonry.
func _solid(a: Vector3, b: Vector3, c: Vector3, d: Vector3, depth: float, tone: Color) -> void:
	var dz := Vector3.BACK * depth
	_quad(a + dz, b + dz, c + dz, d + dz, tone)
	_quad(a, b, b + dz, a + dz, tone.darkened(0.35))
	_quad(b, c, c + dz, b + dz, tone.darkened(0.18))
	_quad(c, d, d + dz, c + dz, tone.lightened(0.14))
	_quad(d, a, a + dz, d + dz, tone.darkened(0.18))


func _box(x: float, y: float, z: float, w: float, h: float, depth: float, tone: Color) -> void:
	var a := Vector3(x,y,z)
	var b := a + Vector3.RIGHT * w
	_solid(a, b, b + Vector3.UP * h, a + Vector3.UP * h, depth, tone)


func _level(row: float) -> float:
	if row >= 39:
		return (72.0 - row) * LEDGE / 33.0
	return height - row * (height - LEDGE) / 39.0


func _painting(left: float, right: float, row: float, end: float, z: float,
		u := 0.0, w := 48.0) -> void:
	var top := _level(row)
	var bottom := _level(end)
	_quad(Vector3(left,bottom,z), Vector3(right,bottom,z), Vector3(right,top,z),
		Vector3(left,top,z), Color.WHITE, Rect2((kind-1)*48 + u, end, w, row-end))


func _front(width: float, shift: float) -> void:
	var left := shift - width * 0.5
	var right := shift + width * 0.5
	# Close each setback with masonry returns perpendicular to the street.
	for x in [left, right]:
		_quad(Vector3(x,0,lower),Vector3(x,0,-0.53),Vector3(x,LEDGE,-0.53),
			Vector3(x,LEDGE,lower), STONE.darkened(0.25))
	_quad(Vector3(-0.5,LEDGE,0),Vector3(-0.5,LEDGE,-0.56),Vector3(0.5,LEDGE,-0.56),
		Vector3(0.5,LEDGE,0), WOOD.darkened(0.34))
	_painting(-0.5,0.5,12,39,0)
	# Close the exposed cheeks when the next roof is lower.
	for edge in [-0.499, 0.499]:
		_quad(Vector3(edge,LEDGE,-0.53), Vector3(edge,LEDGE,0),
			Vector3(edge,_level(12),0), Vector3(edge,_level(12),-0.53), STONE.darkened(0.2))
	if kind == 9:
		_gate(left, width)
	else:
		_painting(left,right,39,72,lower)
		_box(left,0,lower,width,0.072,0.029,STONE)
		var door: Array = DOORS[kind-1]
		if not door.is_empty() and kind != 10:
			var x: float = left + door[0] / 48.0 * width
			var w: float = width * door[2] / 48.0
			var top := _level(door[1])
			var trim := OAK if kind in [1,2,7,8] else TRIM
			for jamb in [x - 0.022, x + w - 0.014]:
				_box(jamb,0.045,lower,0.036,top - 0.045,0.060,trim)
				_box(jamb-0.009,top-0.07,lower,0.054,0.07,0.075,trim)
			_box(x-0.04,top,lower,w+0.08,0.046,0.083,trim)
			_box(x-0.035,0,lower,w+0.07,0.056,0.094,STONE.lightened(0.14))
			_box(x+w*0.74,0.35,lower,0.025,0.047,0.027,Color("#bd9961"))
			# Wrought hinges and uneven plank doors.
			for y in [0.18, top - 0.15]:
				_box(x + 0.019, y, lower + 0.003, w * 0.47, 0.026, 0.012, IRON)
				_box(x + w * 0.47, y - 0.006, lower + 0.013, 0.024, 0.038, 0.006, IRON)
			if kind == 8 or variation == 1:
				_strut(Vector2(x + 0.025,0.21), Vector2(x+w-0.024,top-0.127), lower+0.002, 0.032, 0.012, WOOD)
		if kind == 11:
			for center in [0.25, 0.75]:
				_arch(left + center * width, 0.61, 0.196 * width, 0.24, 0.043, lower, 0.082)
		for x in [left, right-0.042]:
			_box(x,0.06,lower,0.042,0.9,0.043,WOOD if kind == 8 else STONE)
	# Projected lintels, layered mouldings and corbels cast their own dark undersides.
	_box(-0.5,0.942,-0.008,1,0.066,0.064,WOOD if kind in [7,8] else STONE)
	_box(-0.5,1.007,-0.006,1,0.024,0.093,TRIM)
	if lower < -0.055:
		for x in [-0.43, 0.39]:
			_box(x,0.875,lower,0.045,0.077,-lower+0.04,WOOD)
			_box(x,0.79,lower,0.045,0.086,0.055-lower*0.4,WOOD)
	for pane in WINDOWS[kind-1]:
		if pane[1] >= 39 and kind in [1, 3, 5, 7]:
			continue
		_window(pane, width, left)
	_upper_details()
	_trade_front(left, width)
	_roof()


func _window(pane: Array, width: float, start: float) -> void:
	var upper: bool = pane[1] < 39
	var x: float = (-0.5 if upper else start) + pane[0] / 48.0 * (1.0 if upper else width)
	var w: float = pane[2] / 48.0 * (1.0 if upper else width)
	var top := _level(pane[1])
	var bottom := _level(pane[1]+pane[3])
	var z := 0.0 if upper else lower
	var bay := upper and kind in [1,3,8] and variation != 2
	var out := (0.15 if upper else 0.08) if bay else 0.015
	if bay:
		_box(x,bottom,z,w,top-bottom,out-0.003,WOOD)
		_painting(x,x+w,pane[1],pane[1]+pane[3],z+out,pane[0],pane[2])
	for post in [x - 0.009, x + w - 0.008]:
		_box(post,bottom,z,0.017,top-bottom,out+0.018,STONE)
	_box(x-0.023,bottom-0.046,z,w+0.046,0.046,out+0.058,TRIM)
	_box(x-0.016,top,z,w+0.032,0.039,out+0.036,SLATE if bay else STONE)
	if kind in [3,6,9]:
		for i in range(1, int(w*11)):
			_box(x+w*i/int(w*11),bottom,z+out,0.009,top-bottom,0.012,IRON)


func _arch(x: float, y: float, rx: float, ry: float, band: float, z: float, depth: float) -> void:
	for i in 13:
		var a := i * PI / 13.0
		var b := (i + 1) * PI / 13.0
		var origin := Vector3(x,y,z)
		var inner_a := origin + Vector3(cos(a)*rx, sin(a)*ry, 0)
		var inner_b := origin + Vector3(cos(b)*rx, sin(b)*ry, 0)
		var outer_a := inner_a + Vector3(cos(a),sin(a),0)*band
		var outer_b := inner_b + Vector3(cos(b),sin(b),0)*band
		_solid(inner_a,outer_a,outer_b,inner_b,depth+(0.021 if i==6 else 0.004*(i%2)),
			TRIM if i == 6 else STONE.lightened(0.047*(i%3)))
	for j in [x-rx-band, x+rx]:
		for k in 5:
			_box(j,k*y/5,z,band,y/5,depth-0.01,IRON)
			_box(j,k*y/5,z+depth-0.011,band,y/5-0.004,0.011,STONE.lightened((k%2)*0.09))


func _gate(left: float, width: float) -> void:
	# The ironwork stands in front of a recessed portal. No painted bars.
	var rx := width*0.32
	var cx := left + width*0.5
	var spring := 0.55
	var ry := 0.32
	var back := lower - 0.24
	_painting(left,cx-rx,39,72,lower,0,6)
	_painting(cx+rx,left+width,39,72,lower,42,6)
	_box(cx-rx,0,back,2*rx,LEDGE,0.009,Color("#141820"))
	_arch(cx,spring,rx,ry,0.063,back,0.31)
	for i in 13:
		var a := PI*i/13
		var b := PI*(i+1)/13
		var p := Vector3(cx+rx*cos(a),spring+ry*sin(a),lower)
		var q := Vector3(cx+rx*cos(b),spring+ry*sin(b),lower)
		_quad(q,p,Vector3(p.x,LEDGE,lower),Vector3(q.x,LEDGE,lower),Color("#795349"))
	var bars := 3 + variation
	for i in range(-bars, bars+1):
		var t := float(i)/(bars+0.5)
		var x := cx + t*rx
		var h := spring+ry*sqrt(1.0-t*t)
		var bar_width := 0.069 if variation == 1 else 0.021
		_box(x - bar_width * 0.5, 0.02, lower-0.094, bar_width, h-0.02,
			0.023, WOOD.lightened(0.04 * (i%3)) if variation == 1 else Color("#515561"))
		for y in [0.17,0.485]:
			_box(x-0.007,y+0.007,lower-0.035,0.014,0.014,0.008,STONE)
	for y in [0.17,0.485]:
		_box(cx-rx,y,lower-0.069,2*rx,0.03,0.034,IRON)
	_box(cx-0.042,0.378,lower-0.066,0.084,0.121,0.05,Color("#77634f"))
	_box(cx-0.009,0.41,lower-0.015,0.018,0.046,0.008,IRON)
	_box(cx-rx,0,back,rx*2,0.035,0.32,STONE)


func _awning() -> void:
	for i in 12:
		var x := -0.5 + i / 12.0
		var a := Vector3(x,0.83,0.31)
		var b := a + Vector3.RIGHT/12
		var cloth: Color = BANNERS[variation] if i % 2 == 0 else PLASTER
		_quad(a,b,Vector3(b.x,1.057,0.004),Vector3(a.x,1.057,0.004),cloth)
		_box(x,0.761,0.30,1.0/12,0.07,0.014,cloth)


func _balcony() -> void:
	_box(-0.43,1.027,0,0.86,0.04,0.245,STONE)
	for i in 11:
		_box(-0.41+i*0.08,1.067,0.219,0.014,0.205,0.018,IRON)
	_box(-0.43,1.266,0.21,0.86,0.024,0.035,WOOD)
	for x in [-0.422,0.406]:
		_box(x,1.266,0,0.016,0.024,0.22,WOOD)


func _roof() -> void:
	var y := _level(12)
	var peak := height + 0.04 + variation*0.087
	var roof: Color = [SLATE,Color("#704640"), Color("#454e56")][variation]
	_box(-0.5,y-0.046,0,1,0.047,0.115,SLATE)
	if kind == 10:
		# Square belfry with a tapered spire and cross finial.
		_box(-0.51,y-0.018,-0.8,1.02,0.085,0.916,STONE)
		for i in 4:
			var pivot := Vector3(0,y+0.067,-0.35)
			var a := pivot + Vector3(-0.51,0,0.51).rotated(Vector3.UP,i*PI*0.5)
			var b := pivot + Vector3(0.51,0,0.51).rotated(Vector3.UP,i*PI*0.5)
			var tip := Vector3(0,peak+0.28,-0.35)
			_quad(a,b,tip+(b-pivot)*0.035,tip+(a-pivot)*0.035,roof)
		_box(-0.021,peak+0.22,-0.368,0.042,0.32,0.041,PALE)
		_box(-0.105,peak+0.41,-0.37,0.21,0.04,0.046,PALE)
	elif kind in [6,9] or (variation == 2 and kind == 4):
		_box(-0.499,y-0.015,-0.67,0.998,peak-y-0.12,0.715,STONE)
		for i in 5:
			_box(-0.496+i*0.214,peak-0.126,-0.204,0.14,0.145,0.259,STONE.lightened(0.07))
		_box(-0.5,peak-0.182,-0.21,1,0.053,0.278,TRIM)
	else:
		var ridge := 0.089 if variation != 1 else -0.12
		for side in [-1,1]:
			var a := Vector3(ridge,peak,0.084)
			var b := Vector3(side*0.505,y,0.084)
			var depth := Vector3.FORWARD*0.77
			_quad(a,b,b+depth,a+depth,roof)
			_quad(a,b,b+Vector3.DOWN*0.045,a+Vector3.DOWN*0.045,WOOD)
			_quad(a,b,Vector3(b.x,y-0.02,0.084),Vector3(ridge,y-0.02,0.084),PLASTER)
			_strut(Vector2(ridge,peak),Vector2(b.x,y),0.085,0.049,0.016,WOOD)
			_strut(Vector2(ridge,y),Vector2(ridge,y).lerp(Vector2(b.x,peak),0.45),
				0.085,0.03,0.011,WOOD)
		_box(ridge-0.018,y,0.087,0.036,peak-y,0.019,WOOD)
	if kind in [1,3,4,7] and variation != 2:
		_box(0.24,y,-0.43,0.11,peak-y+0.12,0.12,WOOD)
		_box(0.218,peak+0.09,-0.45,0.154,0.052,0.16,STONE)


func _exit_marker(at: Vector2, material: ShaderMaterial) -> void:
	add_child(entrance)
	entrance.position = Vector3(at.x,0,at.y)
	_begin()
	for i in 20:
		var a := Vector3(cos(TAU*i/20),0,sin(TAU*i/20))
		var b := Vector3(cos(TAU*(i+0.88)/20),0,sin(TAU*(i+0.88)/20))
		var lift := Vector3.UP*0.006
		_quad(a*0.49+lift,b*0.49+lift,b*0.54+lift,a*0.54+lift,Color.WHITE,Rect2(-5,0,0,0))
	for i in 2:
		var arm := Vector3(cos(PI*i*0.5),0,sin(PI*i*0.5))*0.09
		_quad(Vector3.UP*0.81,Vector3.UP*0.60+arm,Vector3.UP*0.39,
			Vector3.UP*0.60-arm,Color.WHITE,Rect2(-5,0,0,0))
	var marker := MeshInstance3D.new()
	marker.mesh = surfaces.commit()
	marker.material_override = material
	entrance.add_child(marker)
	entrance.visible = false


func _strut(p: Vector2, q: Vector2, z: float, width: float, depth: float, tone: Color) -> void:
	var offset := (q - p).orthogonal().normalized() * width * 0.5
	var a := Vector3(p.x, p.y, z)
	var b := Vector3(q.x, q.y, z)
	var edge := Vector3(offset.x, offset.y, 0)
	_solid(a + edge, b + edge, b - edge, a - edge, depth, tone)


func _upper_details() -> void:
	var eave := _level(12)
	if kind in [1,2,4,7,8]:
		# Heavy uprights, curved-looking knee braces and exposed floor joists.
		for side in [-1, 1]:
			var edge: float = side * 0.467
			_box(edge-0.025,1.028,0,0.05,eave-1.03,0.048,WOOD)
			_strut(Vector2(edge,1.043),Vector2(side*0.28,1.19),0.003,0.04,0.049,OAK)
		for i in 5:
			_box(-0.435 + i*0.204,0.898,lower,0.045,0.043,0.065-lower,OAK)
		if variation == 1:
			_box(-0.495,eave-0.135,0,0.99,0.034,0.052,OAK)
	if kind in [2,4,6] and variation != 2:
		_balcony()
	if kind in [2,4,6,10] and variation != 1:
		var x := -0.44 if kind != 10 else 0.30
		_pennant(x, 1.41, 0.54, 0.074)
	if kind == 8:
		for x in [-0.33, 0.31]:
			_box(x-0.045,1.064,0,0.09,0.34,0.029,WOOD)
			_strut(Vector2(x-0.04,1.08),Vector2(x+0.04,1.386),0.03,0.023,0.015,TRIM)


func _pennant(x: float, top: float, length: float, z: float) -> void:
	var fabric: Color = BANNERS[(variation+kind)%3]
	_box(x-0.025,top,0,0.19,0.023,z+0.018,IRON)
	for i in 5:
		var bottom: float = top - length + absf(2.0-i)*0.025
		_box(x+i*0.027,bottom,z,0.027,top-bottom,0.009 + (i%2)*0.004,
			PALE if i in [0,4] else fabric.darkened(0.10*(i%2)))
	_box(x+0.056,top-0.22,z+0.014,0.021,0.15,0.004,PALE)
	_box(x+0.031,top-0.136,z+0.015,0.07,0.021,0.004,PALE)


func _trade_front(left: float, width: float) -> void:
	var middle := left + width * 0.5
	match kind:
		1, 3, 5, 7:
			var pane: Array = WINDOWS[kind-1].back()
			var x: float = left + width * pane[0] / 48.0
			var span: float = width * pane[2] / 48.0
			_stall(x, span)
			if kind == 7:
				_awning()
			else:
				_sign(x + span*0.54, kind)
		2, 4:
			# Porch with a sloping slate hood above the door.
			var a := Vector3(middle-width*0.31,0.811,lower+0.23)
			var b := a + Vector3.RIGHT * width*0.62
			_quad(a,b,Vector3(b.x,0.937,lower+0.006),Vector3(a.x,0.937,lower+0.006),SLATE)
			_box(a.x,0.786,a.z-0.025,width*0.62,0.03,0.028,OAK)
			_sign(left + width * 0.859, kind)
			for side in [-1,1]:
				var x: float = middle+side*width*0.383
				if kind == 2:
					_keg(x,0.075,lower+0.014,width*0.14)
				else:
					_pennant(x-0.067,0.872,0.49,lower+0.047)
		6:
			if variation == 1:
				_sign(left + width*0.19, 4)
			for x in [left+0.075,left+width-0.13]:
				_box(x,0,lower,0.056,0.84,0.074,STONE)
				_box(x-0.02,0,lower,0.096,0.195,0.092,TRIM)
				_box(x-0.02,0.81,lower,0.096,0.065,0.088,TRIM)
		8:
			var x := left + width*0.47
			_box(x,0,lower,0.056,0.94,0.053,OAK)
			_strut(Vector2(x + 0.025,0.58),Vector2(x+width*0.355,0.91),lower+0.002,0.048,0.059,WOOD)
			if variation == 2:
				_keg(left+width*0.703,0.073,lower+0.008,0.149)
		10:
			_chapel(middle, width)
		11:
			for side in [-1,1]:
				var x: float = middle + width * side * 0.25
				_box(x-width*0.17,0.235,lower,width*0.34,0.041,0.089,OAK)
				for i in 3:
					_vessel(x + (i-1)*width*0.089,0.276,lower+0.044,0.047,
						0.089+0.026*((i+variation)%3),BANNERS[(i+variation)%3])


func _stall(x: float, span: float) -> void:
	# A pair of folded shutters become a shop counter and a rain canopy.
	var h := 0.738 if kind != 3 else 0.699
	var back := lower + 0.007
	_box(x-0.012,0.266,lower,span+0.024,h-0.266,0.006,CHARCOAL)
	_box(x-0.013,0.23,back,span+0.026,0.053,0.089,OAK)
	for post in [x-0.024,x+span-0.004]:
		_box(post,0.16,back,0.026,h-0.13,0.047,WOOD)
	if kind != 7:
		var a := Vector3(x-0.04,h-0.039,lower+0.137)
		var b := a + Vector3.RIGHT * (span+0.08)
		_quad(a,b,Vector3(b.x,h+0.09,lower),Vector3(a.x,h+0.09,lower),WOOD)
		_box(a.x,a.y-0.02,a.z-0.02,span+0.08,0.021,0.022,OAK)
	if kind == 3:
		# Crossed iron blades, leather grips and a stepped anvil.
		for s in [-1,1]:
			var base := Vector2(x+span*(0.5+s*0.29),0.425)
			var end := Vector2(x+span*(0.5-s*0.306),0.664)
			var level: float = back + 0.021 + s*0.009
			_strut(base,end,level,0.026,0.006,TRIM)
			_strut(base,base+(base-end)*0.193,level,0.022,0.006,OAK)
			_strut(base+Vector2(-0.04,s*0.031),base+Vector2(0.04,-s*0.031),level,0.018,0.008,PALE)
		_box(x+span*0.36,0.283,back,span*0.28,0.061,0.074,IRON)
		_box(x+span*0.24,0.344,back,span*0.52,0.029,0.077,STONE)
	elif kind == 5:
		for row in 2:
			var y := 0.283 + row * 0.188
			if row:
				_box(x,y-0.021,back,span,0.021,0.062,OAK)
			for i in 4:
				_vessel(x+span*(0.12+i*0.248),y,back+0.032,span*0.167,
					0.07+0.026*((i*2+row+variation)%3),BANNERS[(i+row)%3].lightened(0.18))
	elif kind == 7 and variation != 1:
		for i in 5:
			var length := 0.144 + 0.03*(i%3)
			var z := back + 0.089
			_box(x+i*span/5,0.288-length,z,span/5-0.009,length,0.004,BANNERS[(variation+i)%3])
			_box(x+i*span/5,0.306-length,z+0.004,span/5-0.009,0.013,0.002,PALE)
	else:
		for row in 2:
			for i in 3-row:
				var mid := x + span * (0.181 + i*0.31 + 0.15*row)
				var size := span * 0.249
				var y := 0.283+0.05*row
				var dough := Color("#c69654") if kind==1 else Color("#ad6042")
				_box(mid-size*0.5,y,back+0.019,size,0.033,0.053,dough.darkened(0.19))
				_box(mid-size*0.35,y+0.033,back+0.024,size*0.7,0.017,0.041,dough)


func _vessel(x: float, y: float, z: float, w: float, h: float, clay: Color) -> void:
	_box(x-w*0.5,y,z-w*0.36,w,h*0.67,w*0.72,clay)
	_box(x-w*0.23,y+h*0.67,z-w*0.22,w*0.46,h*0.33,w*0.44,clay.lightened(0.12))
	_box(x-w*0.31,y+h*0.93,z-w*0.27,w*0.62,h*0.07,w*0.54,PLASTER)


func _keg(x: float, y: float, z: float, size: float) -> void:
	_box(x-size*0.5,y,z,size,size*1.45,0.079,OAK)
	for i in [0.19,1.06]:
		_box(x-size*0.53,y+size*i,z,size*1.06,0.022,0.084,IRON)


func _chapel(x: float, w: float) -> void:
	_arch(x,0.492,w*0.213,0.328,0.05,lower,0.067)
	for side in [-1,1]:
		var foot: float = x + side*w*0.374
		_box(foot-0.06,0,lower,0.12,1.147,0.084,STONE)
		_box(foot-0.078,0,lower,0.156,0.204,0.096,TRIM)
		_box(foot-0.07,0.71,lower,0.14,0.061,0.095,TRIM)
	for i in 8:
		var angle := PI * i/4
		var center := Vector2(0,1.45)
		_strut(center,center+Vector2.from_angle(angle)*0.216,0.043,0.025,0.03,TRIM)
		var q := center + Vector2.from_angle(angle+PI/4)*0.216
		_strut(center+Vector2.from_angle(angle)*0.216,q,0.04,0.044,0.026,STONE)
	_box(-0.026,0.419,lower+0.002,0.052,0.24,0.043,PALE)
	_box(-0.086,0.557,lower+0.003,0.172,0.033,0.047,PALE)


func _sign(x: float, trade: int) -> void:
	# Double-sided painted silhouettes on projecting signs are readable down alleys.
	var icons := {
		1:[0,10,20,0,62,127,62], # Bread
		2:[60,2,125,85,87,84,124], # Tankard
		3:[0,127,62,28,24,60,0], # Anvil
		4:[8,28,42,93,42,8,0], # Scales
		5:[28,8,8,20,62,127,62], # Flask
	}
	var icon: Array = icons[trade]
	var z := 0.114
	var bottom := 0.658 + 0.012*variation
	var size := 0.173
	var top := bottom + size
	_box(x-0.013,top+0.067,lower,0.026,0.024,z+size+0.034-lower,IRON)
	for t in [0.16,0.82]:
		_box(x-0.007,top-0.002,z+t*size,0.014,0.073,0.011,IRON)
	_box(x-0.016,bottom,z,0.032,size,size,WOOD)
	_quad(Vector3(x+0.016,bottom,z),Vector3(x-0.016,bottom,z),
		Vector3(x-0.016,top,z),Vector3(x+0.016,top,z),WOOD)
	for side in [-1,1]:
		var axis := Vector3(x+side*0.017,bottom+0.009,z+0.009)
		var leg := Vector3.UP * (size-0.018)
		var run := Vector3.BACK * (size-0.018)
		_quad(axis,axis+run,axis+run+leg,axis+leg,BANNERS[(variation+trade)%3].darkened(0.37))
		# Each uninterrupted run of painted pixels shares one face.
		for row in 7:
			var start := -1
			for col in 8:
				if (icon[row] & (1<<col)) != 0:
					if start < 0:
						start = col
				elif start >= 0:
					var a := Vector3(x+side*0.019,top-0.024-(row+1)*0.018,z+0.024+start*0.018)
					var b := a + Vector3.BACK * 0.018 * (col-start)
					_quad(a,b,b+Vector3.UP*0.018,a+Vector3.UP*0.018,PALE)
					start = -1
