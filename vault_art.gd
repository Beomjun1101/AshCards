extends "res://shop_exterior.gd"

const STONE := Color("#868081")
const SLATE := Color("#373244")
const TEAL := Color("#83e4cb")
const COVERS := [Color("#934934"),Color("#5c8478"),Color("#756194"),Color("#91643e"),Color("#474769")]
const FABRIC := [Color("#923d39"),Color("#326467"),Color("#435a93"),Color("#51663e"),Color("#884028"),Color("#6c3253")]
const HAZE := [Color("#332728"),Color("#222c31"),Color("#272842"),Color("#253129"),Color("#3e2624"),Color("#322538")]
var gems := {}
var pedestals := {}
var lamps := PackedVector2Array()
var district := 0
var material: ShaderMaterial


func _begin() -> void:
	_mesh.clear()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_swing = Transform3D.IDENTITY


func _finish() -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = _mesh.commit()
	piece.material_override = material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece


func _orient(at: Vector2, dir: Vector2) -> void:
	var n := Vector3(dir.x,0,dir.y)
	_swing = Transform3D(Basis(Vector3.UP.cross(n),Vector3.UP,n),Vector3(at.x,0,at.y))


func _rod(p: Vector2, q: Vector2, z: float, w: float, color: Color, lit:=false) -> void:
	var old := _swing
	var d := q-p
	_swing = old*Transform3D(Basis(Vector3.BACK,d.angle()),Vector3(p.x,p.y,z))
	_box(-w*0.5,-w*0.5,0,d.length()+w,w,w,color,lit)
	_swing = old


func _diamond(h: float, r: float, z: float, tone: Color) -> void:
	var corners := [Vector2(0,h+r),Vector2(r*0.67,h),Vector2(0,h-r),Vector2(-r*0.67,h)]
	for i in 4:
		_rod(corners[i],corners[(i+1)%4],z,0.014,tone,true)
	_box(-0.014,h-0.033,z+0.011,0.028,0.066,0.018,GOLD,true)


func _door() -> void:
	_box(-0.38,0,-0.24,0.76,0.92,0.26,IRON)
	for i in 10:
		var x := i*0.054-0.27
		var h := 0.81-absf(x+0.027)*0.42
		_box(x,0,0.024,0.052,h,0.021,WOOD.lightened(0.05*(i%3)))
	for side in [-1.0,1.0]:
		for n in 6:
			_box(0.323*side-0.05,0.112*n,0.023,0.10,0.108,0.068,STONE.lightened(0.045*(n%3)))
		_rod(Vector2(0.31*side,0.68),Vector2(0,0.851),0.04,0.09,LINEN)
		for h in [0.12,0.57]:
			_box(0.17*side-0.092,h,0.05,0.184,0.028,0.017,BRASS)
		_box(0.30*side-0.027,0.4,0.085,0.054,0.11,0.038,TEAL,true)
	_diamond(0.47,0.135,0.054,TEAL)
	_box(-0.37,0,0.06,0.74,0.034,0.157,STONE)
	_box(-0.32,0.034,0.058,0.64,0.022,0.071,LINEN)


func entrance(c: Node, tile: Vector2i, dir: Vector2) -> void:
	material = c.street.street_material
	_begin()
	_orient(Vector2(tile)+Vector2(0.5,0.5)+dir*0.512,dir)
	_door()
	_finish()


func _panel(seed_id: int) -> void:
	match district:
		0:
			# Books with uneven spines and gilt bands.
			for n in 4:
				var y := 0.14+0.207*n
				_box(-0.435,y,0.008,0.87,0.025,0.085,WOOD)
				for i in 12:
					var k := absi(hash(Vector2i(seed_id+i,n)))
					var h := 0.106+0.017*(k%5)
					var x := -0.411+0.069*i
					_box(x,y+0.025,0.012,0.061,h,0.066,COVERS[(k/5)%5])
					_box(x,y+0.04,0.078,0.061,0.011,0.004,LINEN)
		1:
			for i in 9:
				_box(-0.42+i*0.094,0.12,0.012,0.089,0.83,0.022,WOOD.lightened((i%3)*0.062))
			_rod(Vector2(-0.37,0.18),Vector2(0.35,0.88),0.034,0.046,LINEN)
			for h in [0.14,0.87]:
				_box(-0.43,h,0.036,0.86,0.038,0.03,IRON)
		2:
			for i in 12:
				var a := Vector2.from_angle(TAU*i/12.0)
				var b := a.rotated(PI/6)
				var p := Vector2(0,0.55)+a*0.32
				_rod(p,p+(b-a)*0.32,0.022,0.026,LINEN)
				_rod(p,Vector2(0,0.55)+a*0.08,0.02,0.036,Color("#7867b3") if i%2 else Color("#508da8"),true)
			_diamond(0.55,0.095,0.043,TEAL)
		3:
			for n in 5:
				var x := -0.32+n*0.16
				_box(x,0.15,0.022,0.019,0.793,0.021,LINEN)
				for j in range(2+(seed_id+n*3)%6):
					var a := Vector2(x+sin(j*2.1+n)*0.031,0.93-j*0.105)
					_rod(a,a+Vector2(0.042 if j%2 else -0.046,-0.058),0.059,0.041,Color("#629463").lightened(j*0.035))
		4:
			for i in 11:
				var h := 0.20+0.15*absf(sin(i*4.5))
				_box(i*0.06-0.30,0.125,0.017,0.048,h,0.012,Color("#ed6330"),true)
				_box(i*0.06-0.317,0.11,0.03,0.025,0.4,0.038,IRON)
			for i in 3:
				_box(-0.42,0.52+i*0.115,0.014,0.84,0.084,0.063,Color("#aa623e"))
				for x in [-0.26,0.26]:
					_box(x,0.51+i*0.115,0.039,0.044,0.10,0.046,BRASS)
		5:
			for i in range(-5,6):
				var h := 0.15+absi(i)*0.031
				_box(i*0.046-0.023,h,0.02,0.046,0.93-h,0.014,BRASS if absi(i)==5 else FABRIC[5])
			_diamond(0.52,0.168,0.042,GOLD)
			for x in [-0.096,0.0,0.096]:
				_box(x-0.02,0.71,0.05,0.04,0.074,0.01,BRASS)


func _wall(seed_id: int) -> void:
	var col: Color = STONE.lerp(FABRIC[district],0.32)
	_box(-0.501,0,-0.034,1.002,1.34,0.034,col.darkened(0.37))
	for row in 6:
		for j in 3:
			var x := -0.5+j/3.0
			_box(x+0.004,row*0.188,-0.001,0.325,0.181,0.012,col.darkened(0.053*((seed_id+j+row*5)%5)))
	for h in [0.0,0.925,1.08]:
		_box(-0.5,h,0.01,1.0,0.065,0.053,WOOD if district in [0,1] else SLATE)
		_box(-0.5,h+0.065,0.01,1.0,0.022,0.048,LINEN)
	for x in [-0.50,0.417]:
		_box(x,0,0.008,0.083,1.15,0.066,col.lightened(0.16))
		for y in [0.06,0.84]:
			_box(x-0.012,y,0.007,0.105,0.068,0.085,LINEN)
	if seed_id%3:
		_panel(seed_id)
	else:
		_box(-0.075,0.31,0.02,0.15,0.42,0.02,IRON)
		_box(-0.053,0.54,0.051,0.106,0.134,0.048,GOLD,true)
		for h in [0.51,0.665]:
			_box(-0.071,h,0.04,0.142,0.034,0.066,BRASS)

func _pedestal(at: Vector2, vault: bool) -> void:
	_orient(at,Vector2.DOWN)
	for n in 4:
		var width: float = [0.42,0.33,0.24,0.32][n]
		_box(-width*0.5,[0,0.048,0.101,0.286][n],-width*0.5,width,[0.048,0.053,0.185,0.024][n],width,STONE if n%2==0 else BRASS)
	if vault:
		_box(-0.206,0.31,-0.131,0.412,0.187,0.262,WOOD)
		for x in [-0.182,0.148]:
			_box(x,0.309,-0.139,0.034,0.209,0.278,BRASS)
		_box(-0.03,0.369,0.132,0.06,0.086,0.01,GOLD,true)
	else:
		for x in [-0.143,0.119]:
			_box(x,0.31,-0.012,0.024,0.22,0.024,LINEN)


func furnish(c: Node, mat: ShaderMaterial) -> void:
	material = mat
	district = c.chapter
	var layout: Array = c.hall.ROOMS[district]
	var panels := []
	for i in 6:
		_begin()
		_wall(i)
		panels.append(_mesh.commit())
	_begin()
	_box(0,1.324,0,15,0.04,12,SLATE)
	for y in range(1,11):
		for x in range(1,14):
			if layout[y][x]=="#":
				continue
			var p := Vector2(x+0.5,y+0.5)
			_swing = Transform3D.IDENTITY
			var hue: Color = STONE.lerp(FABRIC[district],0.33)
			_box(x+0.006,-0.05,y+0.006,0.988,0.048,0.988,hue.darkened(((x+y)%2)*0.085))
			_box(x-0.001,1.118,y-0.001,1.002,0.164,0.07,WOOD)
			_box(x,1.118,y,0.068,0.162,1.0,IRON)
			for off in [0.0,0.96]:
				_box(x+off,-0.005,y,0.04,0.009,1.0,LINEN)
				_box(x,-0.006,y+off,1.0,0.009,0.04,LINEN)
			if x==int(c.START.x) or layout[y][x] in ["A","B","V"]:
				_box(x+0.15,0.004,y,0.7,0.005,1.0,FABRIC[district])
				for off in [0.19,0.789]:
					_box(x+off,0.009,y,0.021,0.002,1.0,BRASS)
			for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
				if c._cell(Vector2i(p+dir))==0:
					continue
				_orient(p+dir*0.5,-dir)
				if p==c.START and dir==Vector2.DOWN:
					_door()
					continue
				var pane := MeshInstance3D.new()
				pane.mesh = panels[absi(hash(p+dir*0.5))%6]
				pane.transform = _swing
				pane.material_override = mat
				pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(pane)
	_finish()
	for key in ["A","B","V"]:
		_begin()
		var anchor: Vector2 = c.hall.fixtures[key]
		lamps.append(anchor)
		_pedestal(anchor,key=="V")
		pedestals[key] = _finish()
	for key in ["A","B","V"]:
		_begin()
		_diamond(0.0,0.171 if key=="V" else 0.135,0,GOLD if key=="V" else TEAL)
		var gem := _finish()
		var pt: Vector2 = c.hall.fixtures[key]
		gem.position = Vector3(pt.x,0.59,pt.y)
		gems[key] = gem
	sync(c)


func sync(c: Node) -> void:
	for i in 3:
		var key: String = ["A","B","V"][i]
		var gem: MeshInstance3D = gems[key]
		gem.visible = ((c.vaults[c.chapter]|c.hall.current) & (1<<i))==0
		pedestals[key].position.y = 0.0 if gem.visible else -0.47 if i==2 else -0.49
		gem.scale = Vector3.ONE*(1.28 if c.field.active("attune_"+key) else 1.0)
		gem.position.y = (0.69 if i==2 else 0.52)+0.023*sin(c.field.elapsed*2.0+i)
		gem.rotation.y = -c.render_angle

