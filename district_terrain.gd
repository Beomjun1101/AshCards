extends RefCounted

# Crossing rectangles include the occasional item glyph on a deck. Their
# orientation controls grain and railings; posts only face impassable cells.
const SPANS := [
	[],
	[Rect2i(25,10,6,2), Rect2i(23,34,7,2), Rect2i(11,26,2,2),
	 Rect2i(22,21,2,2), Rect2i(27,23,4,2), Rect2i(23,37,8,1)],
	[Rect2i(25,7,3,2), Rect2i(24,15,2,2), Rect2i(29,15,2,2),
	 Rect2i(25,23,2,1), Rect2i(27,36,3,2), Rect2i(27,31,3,1), Rect2i(45,29,1,1)],
	[Rect2i(22,7,9,1), Rect2i(23,17,1,8), Rect2i(22,34,9,2),
	 Rect2i(42,23,3,1)],
	[Rect2i(22,7,8,2), Rect2i(26,20,4,2), Rect2i(23,18,1,1),
	 Rect2i(22,29,4,1), Rect2i(37,35,1,2), Rect2i(28,39,2,1)],
	[Rect2i(22,6,7,2), Rect2i(22,20,2,2), Rect2i(28,20,2,2),
	 Rect2i(22,31,9,2), Rect2i(43,11,1,5)],
]

# Small areas of dressed ground mark each threshold, and reappear at the
# corresponding wharf, cooling yard, grove, furnace or palace entrance.
const COURTS := [
	[],
	[Rect2i(41,36,5,5), Rect2i(14,21,7,2), Rect2i(31,34,6,4)],
	[Rect2i(4,32,4,8), Rect2i(19,7,6,3), Rect2i(36,20,5,5)],
	[Rect2i(5,5,9,3), Rect2i(7,16,10,5), Rect2i(32,2,6,6)],
	[Rect2i(45,4,3,9), Rect2i(15,6,6,3), Rect2i(38,35,10,4)],
	[Rect2i(9,37,10,5), Rect2i(24,16,4,8), Rect2i(41,2,5,8)],
]
const SKIFFS := [Vector2(26.43,8.52),Vector2(23.85,15),Vector2(28.7,21.5),
	Vector2(24.3,30.7),Vector2(29.1,39.35),Vector2(42.0,41.1)]
const TIDE := [Color.BLACK,Color("#3c5763"),Color("#285b66"),Color("#375748"),Color("#a03419"),Color("#465871")]
const STONE := [Color.BLACK,Color("#95877a"),Color("#728591"),Color("#526341"),Color("#4f3d36"),Color("#c7bd9d")]
const METAL := [Color.BLACK,Color("#674936"),Color("#b87349"),Color("#513930"),Color("#403b42"),Color("#bd9351")]
const UP := Vector3.UP
const EAST := Vector3.RIGHT
const SOUTH := Vector3.BACK
const BRASS := Color("#c99a54")
const BONE := Color("#e3daca")
const LEAF := Color("#54623f")
const SLAG := Color("#343036")
const FIRE := Color("#ff8034")
const CRYSTAL := Color("#6eb9c0")
var land: Node3D
var district: int
var rng: RandomNumberGenerator
var cap: Color
var iron: Color
var depth: float


func build(terrain: Node3D) -> void:
	land = terrain
	district = land.district
	rng = land.rng
	cap = STONE[district]
	iron = METAL[district]
	land._start()
	depth = land.WATER if district in [1,4] else -0.17
	for cell: Vector2i in land.water:
		var x := cell.x
		var z := cell.y
		var p := Vector3(x+0.5,0,z+0.5)
		land._flat(x,x+1,depth,z,z+1,TIDE[district],-6.0 if district==4 else land.WATER_TAG)
		for dir in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
			if not land.is_water(cell+dir):
				var n := Vector3(dir.x,0,dir.y)
				_bank(p+n*0.5,n,land.is_bridge(cell+dir))
		_pool(cell,p+UP*depth)
	if district==1:
		for at in SKIFFS:
			land._skiff(at.x,at.y)
	land._finish("DistrictBasins")
	land._start()
	for span: Rect2i in SPANS[district]:
		_bridge(span)
	_courts()
	land._finish("DistrictCrossings")


func _bank(p: Vector3, n: Vector3, deck: bool) -> void:
	var across := n.cross(UP)
	var a := p-across*0.5
	var b := p+across*0.5
	var base := UP*depth
	land._face(a,b,b+base,a+base,cap.darkened(0.36))
	if deck:
		return
	var size := across.abs()
	match district:
		1:
			# Timber seawalls, worn mooring posts and salt lines at low tide.
			land._box(p-n*0.04,size+n.abs()*0.09+UP*0.06,iron)
			land._box(p-n*0.02-UP*0.24,size+n.abs()*0.07+UP*0.029,cap)
			if rng.randi()%3==0:
				land._box(p-n*0.092-UP*0.084,Vector3(0.096,0.6,0.096),iron)
				land._box(p-n*0.092+UP*0.166,Vector3(0.11,0.044,0.11),land.IRON)
		2,5:
			land._box(p-n*0.05,size+n.abs()*0.11+UP*0.078,cap)
			land._box(p-n*0.12-UP*0.06,size+n.abs()*0.046+UP*0.045,iron)
		3:
			for i in 3:
				var tip := p+across*(i-1)*0.33-n*0.16
				_peak(tip-UP*0.147,0.143,0.193,LEAF.lightened(0.07*i),5)
			if rng.randf()<0.5:
				for i in 5:
					var pos := p+across*(i-2)*0.065-n*0.21
					var tip := pos+UP*rng.randf_range(0.08,0.31)-n*0.065
					land._bar(pos+UP*depth,tip,0.009,Color("#9c974a"))
		4:
			# Broken basalt ledges, with the hotter inner face exposed.
			for i in 3:
				var size_y := rng.randf_range(0.31,0.52)
				var at := p+across*(i-1)/3.0-n*rng.randf_range(0.1,0.19)
				_peak(at+UP*depth,0.18,size_y,SLAG.lightened(0.03*i),5)
			land._box(p-n*0.04,size+n.abs()*0.1+UP*0.07,iron)


func _peak(p: Vector3, r: float, h: float, tone: Color, sides := 6) -> void:
	for i in sides:
		var one := Vector3(cos(TAU*i/sides),0,sin(TAU*i/sides))
		var two := Vector3(cos(TAU*(i+1)/sides),0,sin(TAU*(i+1)/sides))
		var tip := p+UP*h
		land._face(p+two*r,p+one*r,tip,tip,tone.lightened((i%2)*0.072))


func _pool(cell: Vector2i, p: Vector3) -> void:
	var index := (cell.x*281+cell.y*13)%23
	match district:
		1:
			if index in [3,8,9]:
				for at in SKIFFS:
					if absf(p.x-at.x)<0.79 and absf(p.z-at.y)<1.34:
						return
				# Sloped salt pans and pale crystal crust along the dock.
				_peak(p,0.465,0.48,Color("#a2a397"))
				_peak(p+UP*0.24,0.25,0.25,BONE)
				_peak(p+SOUTH*0.23-EAST*0.125,0.2,0.33,BONE)
		2:
			if index in [2,9,11]:
				land._box(p,Vector3(0.37,0.21,0.37),iron)
				for i in 4:
					var at := p+Vector3(0.102*cos(i*PI/2),0.09,0.102*sin(i*PI/2))
					var h := rng.randf_range(0.22,0.63)
					land._box(at+UP*h*0.5,Vector3(0.104,h,0.104),CRYSTAL)
					_peak(at+UP*h,0.081,0.12,BONE,4)
		3:
			if index in [1,10,14]:
				# Flooded groves. Branches overhang the rim, trunks never do.
				_peak(p,0.37,0.37,LEAF)
				var h := rng.randf_range(0.95,1.62)
				land._bar(p,p+UP*h,0.067,iron)
				for i in 3:
					var at := p+UP*(h-0.4+i*0.29)
					_peak(at,0.52-i*0.106,0.92,Color("#31453a").lightened(i*0.055),7)
			elif index%3==0:
				for i in 3:
					var at := p+Vector3(0.19*cos(i*2.1),0.004,0.19*sin(i*2.1))
					_peak(at,0.115,0.011,LEAF,7)
					if i==0:
						_peak(at+UP*0.008,0.048,0.05,Color("#dd9aa3"),5)
		4:
			# A bed of glowing clinker between basalt walls.
			for i in 6:
				var at := p+Vector3(rng.randf_range(-0.31,0.31),0.002,rng.randf_range(-0.31,0.31))
				if i%3==0:
					land._flat(at.x-0.085,at.x+0.085,at.y,at.z-0.035,at.z+0.035,FIRE,-6.0)
				else:
					_peak(at,rng.randf_range(0.08,0.18),0.064,SLAG,5)
			if index in [4,7,18]:
				_peak(p,0.35,0.74,SLAG,6)
		5:
			if cell in [Vector2i(25,4),Vector2i(25,10),Vector2i(26,28),Vector2i(26,36),Vector2i(27,40)]:
				_fountain(p)


func _fountain(p: Vector3) -> void:
	land._box(p,Vector3(0.72,0.27,0.72),cap)
	land._box(p+UP*0.26,Vector3(0.31,0.5,0.31),cap)
	land._box(p+UP*0.51,Vector3(0.77,0.11,0.77),iron)
	_peak(p+UP*0.56,0.32,0.88,BONE)
	_peak(p+UP*1.05,0.16,0.45,BRASS)
	for i in 8:
		var axis := Vector3(cos(i*PI/4),0,sin(i*PI/4))
		for j in 5:
			var x := j*0.2
			var y := (j+1)*0.2
			var point := p+axis*0.22+UP*0.7
			land._bar(point+axis*x*0.52-UP*x*x*0.7,point+axis*y*0.52-UP*y*y*0.7,0.018,CRYSTAL)


func _bridge(span: Rect2i) -> void:
	var horizontal := span.size.x>span.size.y
	if span.size.x==span.size.y:
		horizontal = not land.is_water(span.position+Vector2i.LEFT)
	var along := EAST if horizontal else SOUTH
	var across := SOUTH if horizontal else EAST
	var length := span.size.x if horizontal else span.size.y
	var width := span.size.y if horizontal else span.size.x
	var start := Vector3(span.position.x,0,span.position.y)+across*width*0.5
	var bed := iron.darkened(0.5)
	land._flat(span.position.x,span.end.x,-0.014,span.position.y,span.end.y,bed)
	var panels: int = [0,6,3,5,4,2][district]
	for step in length*panels:
		var p := start+along*((step+0.5)/panels)
		var size := along*(1.0/panels-0.009)+across*width+UP*0.058
		match district:
			1,3:
				var color: Color = land.OAK if district==1 else Color("#6d543c")
				land._box(p-UP*0.026,size,color.darkened(rng.randf_range(0.0,0.29)))
				for side: int in [-1,1]:
					var nail := p+across*(width*0.5-0.111)*side
					land._flat(nail.x-0.017,nail.x+0.017,0.005,nail.z-0.016,nail.z+0.016,land.IRON)
			2:
				land._box(p-UP*0.026,size,CRYSTAL.darkened(0.30 if step%2==0 else 0.52))
				land._box(p+UP*0.006,along*0.033+across*width+UP*0.016,iron)
			4:
				land._box(p-UP*0.026,size,iron)
				for signum: int in [-1,1]:
					var middle := p+across*signum*width*0.25+UP*0.011
					land._bar(middle-across*0.087-along*0.049,middle+across*0.087+along*0.049,0.009,SLAG.darkened(0.6))
			5:
				land._box(p-UP*0.026,size,cap if step%2==0 else BONE)
				for side: int in [-1,1]:
					var strip := p+across*(width*0.5-0.154)*side+UP*0.005
					land._box(strip,along*0.5+across*0.061+UP*0.006,iron)
				_diamond(p+UP*0.006,0.089,iron)
	for step in length:
		var base := start+along*(step+0.5)
		for signum: int in [-1,1]:
			var edge := base+across*signum*width*0.5
			var outside := edge+across*signum*0.49
			if land.is_water(Vector2i(floori(outside.x),floori(outside.z))):
				_rail(edge,along,across*signum,step)


func _diamond(p: Vector3, size: float, tone: Color) -> void:
	land._face(p-EAST*size,p+SOUTH*size,p+EAST*size,p-SOUTH*size,tone)


func _rail(p: Vector3, along: Vector3, n: Vector3, step: int) -> void:
	var side := n.abs()
	var at := p+n*0.035
	land._box(at-UP*0.034,along+side*0.082+UP*0.17,iron)
	var a := at-along*0.5
	var b := at+along*0.5
	match district:
		1:
			# Tarred bollards and double ropes beside the planked decks.
			land._box(at-UP*0.012,Vector3(0.117,0.67,0.117),iron)
			for y in [0.149,0.267]:
				land._bar(a+UP*(y-0.054),at+UP*y,0.013,land.ROPE)
				land._bar(at+UP*y,b+UP*(y-0.054),0.013,land.ROPE)
			land._box(at+UP*0.28,Vector3(0.13,0.07,0.13),land.IRON)
		2:
			# Pipe rails with faceted glass caps above the cooling baths.
			land._bar(a+UP*0.204,b+UP*0.204,0.032,iron)
			land._bar(at-UP*0.22,at+UP*0.36,0.037,iron)
			_peak(at+UP*0.29,0.081,0.18,CRYSTAL,4)
			_peak(at+UP*0.29,0.081,-0.08,CRYSTAL,4)
		3:
			# Fallen logs and lichen, broken in places to expose the water.
			land._bar(a+UP*0.053,b+UP*0.053,0.065,iron)
			if step%2==0:
				land._bar(at,at+UP*0.3+n*0.112,0.047,iron)
				_peak(at+UP*0.21+n*0.1,0.137,0.139,LEAF,6)
		4:
			# Iron chains hanging between flared spike-topped pylons.
			land._box(at+UP*0.08,Vector3(0.106,0.62,0.106),SLAG)
			land._box(at+UP*0.289,Vector3(0.138,0.033,0.138),BRASS)
			_peak(at+UP*0.38,0.105,0.17,SLAG,4)
			for j in 10:
				var t := (j+0.5)/10.0
				var height := 0.174+0.11*sin(PI*t)
				land._box(a+along*t+UP*height,along*0.112+side*0.027+UP*(0.03 if j%2 else 0.066),iron)
		5:
			# Royal balustrades, alternating spires and gilded caps.
			land._box(at+UP*0.132,along+side*0.147+UP*0.27,cap)
			land._box(at+UP*0.266,along+side*0.185+UP*0.043,BONE)
			if step%2==0:
				land._box(at+UP*0.357,Vector3(0.18,0.22,0.18),cap)
				land._box(at+UP*0.469,Vector3(0.207,0.042,0.207),iron)
				_peak(at+UP*0.49,0.15,0.279,BONE,4)


func _courts() -> void:
	var rows: Array = land.Maps.PLANS[district]
	for area: Rect2i in COURTS[district]:
		for x in range(area.position.x,area.end.x):
			for z in range(area.position.y,area.end.y):
				if rows[z][x]!="." or land.is_bridge(Vector2i(x,z)):
					continue
				var p := Vector3(x+0.5,0.003,z+0.5)
				match district:
					1:
						# Salt-stained cuts of limestone between tarred timber runners.
						for j in 3:
							var edge := z+j/3.0
							land._flat(x+0.045,x+0.955,p.y,edge+0.013,edge+0.32,cap.darkened(rng.randf_range(0.03,0.23)))
						land._flat(x,x+0.042,p.y,z,z+1,iron)
					2:
						# Small copper diamonds catch the gaps in the blue glass.
						_diamond(p,0.489,Color("#344b5f"))
						_diamond(p+UP*0.001,0.34,cap)
						_diamond(p+UP*0.002,0.112,iron)
					3:
						for j in 7:
							var shift := Vector3(rng.randf_range(-0.34,0.34),-0.001,rng.randf_range(-0.34,0.34))
							_peak(p+shift,rng.randf_range(0.11,0.22),0.007,LEAF.darkened(rng.randf_range(0,0.38)),6)
					4:
						for j in 4:
							var a := p+EAST*(j*0.23-0.345)
							land._flat(a.x-0.105,a.x+0.105,p.y,a.z-0.444,a.z+0.444,SLAG)
							for signum: int in [-1,1]:
								_diamond(a+UP*0.002+SOUTH*(0.389*signum),0.028,cap)
					5:
						for j in 4:
							var a := p+EAST*((j%2)*0.5-0.25)+SOUTH*((j>>1)*0.5-0.25)
							land._flat(a.x-0.243,a.x+0.243,p.y,a.z-0.243,a.z+0.243,cap if j in [1,2] else Color("#647474"))
						_diamond(p+UP*0.001,0.074,iron)
