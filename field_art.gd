extends Node3D

# Legacy chest numbers select weathering only. Every chest has the same odds.
const TRIM := [Color("#70a9cd"),Color("#96b9c2"),Color("#6588ae"),Color("#829fae")]
const WOOD := Color("#87573a")
const IRON := Color("#52535b")
const STONE := Color("#918a7d")
const BRONZE := Color("#cf893b")
const SOLID := -1.0
const JEWEL := -6.0
const SHADOW := -3.0

var pieces: Array[MeshInstance3D] = []
var builder := SurfaceTool.new()


func build(field: Node, material: ShaderMaterial) -> void:
	var shared := {}
	for item in field.items:
		var kind: String = item.kind
		var key := kind + str(item.rank) if kind == "chest" else kind
		if not shared.has(key):
			shared[key] = _model(kind, item.rank)
		var piece := MeshInstance3D.new()
		piece.mesh = shared[key]
		piece.material_override = material
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)
		pieces.append(piece)
	sync(field)


func sync(field: Node) -> void:
	var time := Time.get_ticks_msec() * 0.001
	for i in pieces.size():
		var item: Dictionary = field.items[i]
		var piece := pieces[i]
		piece.visible = item.active
		if not piece.visible:
			continue
		var pos: Vector2 = item.pos
		var coin: bool = item.kind == "coin"
		piece.position = Vector3(pos.x, 0.17 + 0.021*sin(time*2.6+i) if coin else 0.0, pos.y)
		if coin:
			piece.rotation = Vector3(PI*0.5,time*1.55+i,0)


func _model(kind: String, rank: int) -> ArrayMesh:
	builder.clear()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"chest":
			_chest(TRIM[rank-1])
		"coin":
			_round(0.052,0.052,-0.009,0.009,BRONZE,12,JEWEL)
			_round(0.04,0.04,-0.01,0.01,Color("#a46232"),12,JEWEL)
			_box(Vector3(0,0,0),Vector3(0.014,0.026,0.054),Color("#ecc272"),JEWEL)
		"shrine":
			_round(0.171,0.171,0.002,0.003,IRON,8,SHADOW)
			_round(0.148,0.123,0,0.065,STONE,8)
			_round(0.092,0.075,0.065,0.242,STONE.darkened(0.25),6)
			_round(0.112,0.126,0.242,0.285,STONE,8)
			_round(0.116,0.109,0.285,0.30,BRONZE,8)
			_round(0.021,0.069,0.309,0.409,Color("#458e81"),6,JEWEL)
			_round(0.069,0.001,0.409,0.502,Color("#81c2a6"),6,JEWEL)
		"bell":
			_round(0.21,0.20,0.002,0.004,STONE,10,SHADOW)
			_round(0.185,0.135,0.01,0.095,STONE,8)
			for x in [-0.14,0.14]:
				_box(Vector3(x,0.31,0),Vector3(0.042,0.61,0.054),WOOD)
				_box(Vector3(x,0.52,0),Vector3(0.046,0.04,0.06),BRONZE)
			_box(Vector3(0,0.59,0),Vector3(0.41,0.046,0.058),WOOD)
			_round(0.023,0.023,0.45,0.58,IRON,6)
			_round(0.063,0.037,0.46,0.49,BRONZE,12)
			_round(0.078,0.065,0.37,0.46,BRONZE,12)
			_round(0.108,0.078,0.34,0.37,BRONZE,12)
			_round(0.114,0.11,0.316,0.341,Color("#cfa054"),12,JEWEL)
			_round(0.018,0.018,0.26,0.33,IRON,6)
			_round(0.034,0.028,0.24,0.268,BRONZE,6)
		"pool":
			_round(0.38,0.38,0.002,0.003,Color("#506675"),16)
			_round(0.34,0.34,0.003,0.004,Color("#2f4b5e"),16)
			for i in 6:
				_box(Vector3(sin(i*3.6)*0.137,0.006,i*0.071-0.177),Vector3(0.117,0.001,0.009),Color("#779196"))
		"ash":
			_round(0.35,0.337,0.002,0.012,Color("#302c36"),14)
			for i in 17:
				var radius := sqrt(i/17.0)*0.29
				var c := Color("#b24924") if i%3 else Color("#793222")
				_box(Vector3(cos(i*2.4)*radius,0.013,sin(i*2.4)*radius),
					Vector3(0.063,0.013+0.009*(i%3),0.035),c,JEWEL)
		"trap":
			_round(0.329,0.35,0.002,0.026,IRON,16)
			_round(0.293,0.293,0.026,0.027,Color("#25262b"),16)
			_round(0.109,0.097,0.027,0.046,BRONZE.darkened(0.29),8)
			for i in 16:
				var p := Vector3.BACK.rotated(Vector3.UP,i*TAU/16)
				var edge := p.cross(Vector3.UP)*0.048
				var a := p*0.326+Vector3.UP*0.026
				var tip := p*0.251+Vector3.UP*0.10
				_face(a-edge,a+edge,tip,tip,STONE)
		"bridge":
			for i in 7:
				_box(Vector3(0,0.028,(i-3)*0.118), Vector3(0.66+sin(i)*0.06,0.044,0.109),
					WOOD.lightened((i%3)*0.05))
			for x in [-0.24,0.24]:
				_box(Vector3(x,0.057,0),Vector3(0.043,0.018,0.858),IRON)
	return builder.commit()


func _chest(trim: Color) -> void:
	_box(Vector3(0,0.002,0), Vector3(0.414,0.003,0.267),IRON,SHADOW)
	_box(Vector3(0,0.083,0), Vector3(0.36,0.164,0.208),WOOD)
	_box(Vector3(0,0.157,0), Vector3(0.371,0.022,0.221),trim)
	for x in [-0.127,0.127]:
		_box(Vector3(x,0.08,0), Vector3(0.033,0.16,0.217),IRON)
	# Arched oak lid and two curved metal straps.
	for i in 6:
		var p := Vector3(0,0.168,0)
		var a := Vector3.BACK.rotated(Vector3.LEFT,PI*i/6)
		var b := Vector3.BACK.rotated(Vector3.LEFT,PI*(i+1)/6)
		var edge := Vector3.RIGHT*0.18
		_face(p+a*0.104-edge,p+a*0.104+edge,p+b*0.104+edge,p+b*0.104-edge,WOOD.lightened(0.03*(i%2)))
		for side in [-1,1]:
			var center: Vector3 = p+edge*side
			_face(center,center+a*0.104,center+b*0.104,center+b*0.104,WOOD)
			center = p+Vector3.RIGHT*side*0.127
			var band := Vector3.RIGHT*0.017
			_face(center+a*0.109-band,center+a*0.109+band,center+b*0.109+band,center+b*0.109-band,trim)
	for side in [-1,1]:
		_box(Vector3(0,0.15,side*0.113), Vector3(0.071,0.094,0.012),IRON)
		_box(Vector3(0,0.15,side*0.122), Vector3(0.056,0.075,0.007),trim,JEWEL)
		_box(Vector3(0,0.147,side*0.127), Vector3(0.012,0.031,0.004),IRON)


func _round(r0: float, r1: float, y0: float, y1: float, tone: Color, count: int, tag := SOLID) -> void:
	for i in count:
		var a := Vector3.BACK.rotated(Vector3.UP, TAU*i/count)
		var b := Vector3.BACK.rotated(Vector3.UP, TAU*(i+1)/count)
		var lo := Vector3.UP*y0
		var hi := Vector3.UP*y1
		_face(lo+a*r0,lo+b*r0,hi+b*r1,hi+a*r1,tone.darkened(0.09*(i%2)),tag)
		_face(hi,hi+a*r1,hi+b*r1,hi+b*r1,tone,tag)
		if y0 < 0.0:
			_face(lo,lo+b*r0,lo+a*r0,lo+a*r0,tone,tag)


func _box(center: Vector3, size: Vector3, tone: Color, tag := SOLID) -> void:
	var a := center-size*0.5
	var b := a+Vector3.BACK*size.z
	var c := b+Vector3.RIGHT*size.x
	var d := a+Vector3.RIGHT*size.x
	var h := Vector3.UP*size.y
	_face(a+h,b+h,c+h,d+h,tone,tag)
	_face(a,b,b+h,a+h,tone,tag)
	_face(b,c,c+h,b+h,tone,tag)
	_face(c,d,d+h,c+h,tone,tag)
	_face(d,a,a+h,d+h,tone,tag)


func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tone: Color, tag := SOLID) -> void:
	builder.set_uv(Vector2(tag,0))
	builder.set_normal((b-a).cross(c-a).normalized())
	builder.set_color(tone)
	builder.add_vertex(a)
	builder.add_vertex(c)
	builder.add_vertex(b)
	if c != d:
		builder.add_vertex(a)
		builder.add_vertex(d)
		builder.add_vertex(c)
