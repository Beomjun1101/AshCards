extends Node3D

# The street already supplies the stall, shutters, trade goods and door.
# Add a projecting, double-sided brass guild seal to active merchants only.
const BRASS := Color("#e0a854")
const GOLD := Color("#ffda8d")
const IRON := Color("#373137")
const WOOD := Color("#664034")
const LINEN := Color("#cbae7c")
const CLOTH := [Color("#a94e39"),Color("#397a73"),Color("#72568a")]
const EMBLEM := [
	".....#.....",
	"....###....",
	".#########.",
	"..#..#..#..",
	".#.#.#.#.#.",
	"#...###...#",
	"###########",
	".###.#.###.",
	".....#.....",
	"....###....",
	"...#####..."
]
var _mesh := SurfaceTool.new()
var _swing := Transform3D.IDENTITY


func build(city: Node, material: ShaderMaterial, lots: Array, normals: Array) -> void:
	for i in lots.size():
		var tile: Vector2i = lots[i]
		var direction: Vector2 = normals[i]
		var normal := Vector3(direction.x,0,direction.y)
		var footprint: Rect2 = city._footprint(tile)
		var center: Vector2 = footprint.get_center()
		var inset: float = 0.5 - direction.dot(center-Vector2(tile)-Vector2(0.5,0.5)) - absf(direction.dot(footprint.size))*0.5
		var mirror := -1.0 if (absi(hash(tile)) & 4) else 1.0
		var width := footprint.size.y if direction.x else footprint.size.x
		_mesh.clear()
		_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Use the same reflected local coordinates as StreetArchitecture.
		var door: float = [37.0,38.5,15.0][i]
		var x := (door/48.0-0.5)*width
		_entry(x,-inset,i)
		_canopy(i)
		_seal(0.318 if i==0 else -0.11,i)
		var front := MeshInstance3D.new()
		front.name = "Merchant%d" % (i+1)
		front.mesh = _mesh.commit()
		front.material_override = material
		front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(front)
		front.transform = Transform3D(Basis(Vector3.UP.cross(normal)*mirror,Vector3.UP,normal),
				Vector3(center.x,0,center.y)+normal*(absf(direction.dot(footprint.size))*0.5+inset))


func _face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color,lit:=false) -> void:
	_mesh.set_uv(Vector2(-6 if lit else -1,0))
	_mesh.set_color(tone)
	_mesh.set_normal((_swing.basis*(b-a).cross(c-a)).normalized())
	for point in [a,c,b,a,d,c]:
		_mesh.add_vertex(_swing*point)


func _box(x: float,y: float,z: float,w: float,h: float,depth: float,tone: Color,lit:=false) -> void:
	var a := Vector3(x,y,z)
	var b := a+Vector3.RIGHT*w
	var c := b+Vector3.UP*h
	var d := a+Vector3.UP*h
	var f := Vector3.BACK*depth
	_face(a+f,b+f,c+f,d+f,tone,lit)
	_face(b,a,d,c,tone.darkened(0.23),lit)
	_face(a,b,b+f,a+f,tone.darkened(0.4))
	_face(c,d,d+f,c+f,tone.lightened(0.14))
	_face(a,a+f,d+f,d,tone.darkened(0.1),lit)
	_face(b+f,b,c,c+f,tone.darkened(0.1),lit)


func _entry(x: float,z: float,index: int) -> void:
	var half: float = [0.121,0.106,0.111][index]
	for side in [-1,1]:
		var post := x+half*float(side)
		_box(post-0.013,0.047,z+0.055,0.026,0.62,0.015,WOOD)
		for y in [0.075,0.49,0.585]:
			_box(post-0.016,y,z+0.071,0.032,0.026,0.009,BRASS)
	for i in 11:
		var u := (i-5)*0.20
		var arch := 0.63+sqrt(maxf(0.0,1.0-u*u))*0.126
		_box(x+(u-0.11)*half,arch-0.026,z+0.082,0.22*half,0.067,0.021,LINEN if i%2==0 else BRASS)
	_box(x-0.021,0.681,z+0.104,0.042,0.098,0.012,BRASS)
	_box(x-0.01,0.706,z+0.116,0.02,0.032,0.004,GOLD,true)
	# The brass pull is on the same side as the original latch.
	_box(x+0.051,0.33,z+0.036,0.026,0.09,0.015,BRASS)
	_box(x+0.048,0.36,z+0.052,0.032,0.028,0.012,GOLD,true)


func _canopy(index: int) -> void:
	var z := 0.326
	var bottom := 0.832 if index==1 else 0.946
	var cloth: Color = CLOTH[index]
	for i in 10:
		var x := -0.49+i*0.098
		var tone := cloth if i%2==0 else LINEN
		if index!=1:
			var a := Vector3(x,bottom,z)
			var b := a+Vector3.RIGHT*0.098
			_face(a,b,Vector3(b.x,1.11,0.024),Vector3(x,1.11,0.024),tone)
		var h := 0.071 if i%2==0 else 0.055
		_box(x,bottom-h,z-0.008,0.098,h,0.014,tone)
		_box(x+0.012,bottom-h-0.014,z,0.074,0.019,0.009,BRASS)
		_box(x+0.035,bottom-h-0.025,z,0.028,0.012,0.01,BRASS)
	_box(-0.494,bottom,z,0.988,0.023,0.018,WOOD)


func _seal(x: float,index: int) -> void:
	# The guild seal hangs at an angle, readable along the lane and from
	# the front door. Its top clears the HUD on the approach from spawn.
	var z := 0.464
	var y := 0.714
	_box(x-0.013,1.015,0.0,0.026,0.03,0.592,IRON)
	_box(x-0.019,1.009,0.584,0.038,0.047,0.035,BRASS)
	_box(x-0.008,y+0.103,z,0.016,1.015-y-0.103,0.013,IRON)
	_box(x-0.012,0.962,z-0.004,0.024,0.023,0.02,BRASS)
	var swivel := Basis(Vector3.UP,0.38).scaled(Vector3.ONE*0.78)
	var center := Vector3(x,y,z)
	_swing = Transform3D(swivel,center-swivel*center)
	var metal := Color("#745031")
	var face: Color = CLOTH[index].darkened(0.71)
	for i in 16:
		var a := Vector3(0,sin(i*TAU/16),cos(i*TAU/16))
		var b := Vector3(0,sin((i+1)*TAU/16),cos((i+1)*TAU/16))
		var mid := Vector3(x,y,z)
		var rim := Vector3.RIGHT*0.021
		_face(mid-rim+a*0.148,mid-rim+b*0.148,mid+rim+b*0.148,mid+rim+a*0.148,BRASS)
		for signum in [-1,1]:
			var p: Vector3 = mid+rim*signum
			_face(p,p+a*0.128,p+b*0.128,p,face)
			_face(p+a*0.128,p+a*0.139,p+b*0.139,p+b*0.128,metal)
			_face(p+a*0.139,p+a*0.148,p+b*0.148,p+b*0.139,BRASS,true)
	for row in EMBLEM.size():
		for col in EMBLEM[row].length():
			if EMBLEM[row][col]!="#":
				continue
			for edge in [-0.024,0.021]:
				_box(x+edge,y+0.018*(4.5-row),z+0.018*(col-5.5),0.003,0.018,0.018,GOLD,true)
	_swing = Transform3D.IDENTITY
