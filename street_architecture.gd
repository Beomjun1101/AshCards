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
var surfaces := SurfaceTool.new()
var vertex_count := 0
var kind := 0
var height := 0.0
var face_count := 0
var lower := 0.0
var entrance := Node3D.new()
var sections: Array[MultiMeshInstance3D] = []


func build(world: Node2D, heights: Array, material: ShaderMaterial) -> void:
	var groups := {}
	for y in world.MAP_SIZE.y:
		for x in world.MAP_SIZE.x:
			var cell := Vector2i(x, y)
			var style: int = world._cell(cell)
			if not style:
				continue
			var box: Rect2 = world._footprint(cell)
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
				var key := Vector4i(style, roundi(setback * 100), roundi(width * 100), roundi(shift * 200))
				if not groups.has(key):
					groups[key] = []
				groups[key].append(Transform3D(Basis(right, Vector3.UP, normal), center))
				face_count += 1
	for key: Vector4i in groups:
		kind = key.x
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
	for idx in [0,2,1,0,3,2]:
		surfaces.add_index(start + idx)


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
	_painting(-0.5,0.5,0,39,0)
	if kind == 9:
		_gate(left, width)
	else:
		_painting(left,right,39,72,lower)
		_box(left,0,lower,width,0.072,0.029,STONE)
		var door: Array = DOORS[kind-1]
		if not door.is_empty():
			var x: float = left + door[0] / 48.0 * width
			var w: float = width * door[2] / 48.0
			var top := _level(door[1])
			var trim := WOOD if kind in [1,7,8] else TRIM
			for jamb in [x - 0.022, x + w - 0.014]:
				_box(jamb,0.045,lower,0.036,top - 0.045,0.060,trim)
				_box(jamb-0.009,top-0.07,lower,0.054,0.07,0.075,trim)
			_box(x-0.04,top,lower,w+0.08,0.046,0.083,trim)
			_box(x-0.035,0,lower,w+0.07,0.056,0.094,STONE.lightened(0.14))
			_box(x+w*0.74,0.35,lower,0.025,0.047,0.027,Color("#bd9961"))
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
		_window(pane, width, left)
	if kind == 7:
		_awning()
	elif kind in [2, 4, 6]:
		_balcony()
	_roof()


func _window(pane: Array, width: float, start: float) -> void:
	var upper: bool = pane[1] < 39
	var x: float = (-0.5 if upper else start) + pane[0] / 48.0 * (1.0 if upper else width)
	var w: float = pane[2] / 48.0 * (1.0 if upper else width)
	var top := _level(pane[1])
	var bottom := _level(pane[1]+pane[3])
	var z := 0.0 if upper else lower
	var bay := (upper and kind in [1,3,8]) or (kind == 7 and not upper)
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
	for i in range(-5,6):
		var t := float(i)/5.5
		var x := cx + t*rx
		var h := spring+ry*sqrt(1.0-t*t)
		_box(x-0.009,0.02,lower-0.092,0.018,h-0.02,0.024,Color("#515561"))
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
		var cloth := Color("#723934") if i % 2 == 0 else Color("#998663")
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
	_box(-0.5,y-0.046,0,1,0.047,0.115,SLATE)
	var peak := height + 0.04
	for side in [-1,1]:
		var a := Vector3(0,peak,0.084)
		var b := Vector3(side*0.535,y,0.084)
		var depth := Vector3.FORWARD*0.76
		_quad(a,b,b+depth,a+depth,SLATE)
		_quad(a,b,b+Vector3.DOWN*0.04,a+Vector3.DOWN*0.04,STONE)
		_quad(a,b,Vector3(b.x,y-0.02,0.084),Vector3(0,y-0.02,0.084),SLATE.darkened(0.17))
	if kind in [1,4,7,9]:
		_box(0.24,y,-0.43,0.11,height-y+0.12,0.12,WOOD)
		_box(0.218,height+0.09,-0.45,0.154,0.052,0.16,STONE)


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
