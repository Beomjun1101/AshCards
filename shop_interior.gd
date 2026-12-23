extends RefCounted

# A tiny, layered shop portrait. Everything is painted on an integer grid,
# including the bevels on the scale, shutters and the merchant's brass mask.
const VOID := Color("#100f17")
const DARK := Color("#231a22")
const OAK := Color("#43282a")
const OXBLOOD := Color("#6a3830")
const CEDAR := Color("#975337")
const BRASS := Color("#c58543")
const HONEY := Color("#eda957")
const LIGHT := Color("#ffe399")
const WICK := Color("#fff0be")
const IRON := Color("#35333d")
const PEWTER := Color("#70606a")
const MIST := Color("#94888b")
const TEAL := Color("#3b746f")
const JADE := Color("#8cc1a3")
const CLOAK := [
	[Color("#39212b"),Color("#74322e"),Color("#b55431"),Color("#e18845")],
	[Color("#1a262b"),Color("#284445"),Color("#437168"),Color("#85a592")],
	[Color("#282334"),Color("#493751"),Color("#805579"),Color("#b58192")]
]
var _page := Image.create_empty(190,270,false,Image.FORMAT_RGB8)
var _random := RandomNumberGenerator.new()


func paint(district: int) -> Texture2D:
	_random.seed = 327+district
	_page.fill(DARK)
	_shop(district)
	_merchant(district)
	_regalia(district)
	_counter()
	_scales()
	_candle(23,207,43)
	_candle(12,211,26)
	# The candle catches the lower edge of the hood and the nearest shelf.
	_glow(23,161,40,HONEY,0.18)
	return ImageTexture.create_from_image(_page)


func _r(x: int,y: int,w: int,h: int,tone: Color) -> void:
	var area := Rect2i(x,y,w,h).intersection(Rect2i(0,0,190,270))
	if area.has_area():
		_page.fill_rect(area,tone)


func _line(x: int,y: int,u: int,v: int,tone: Color,px:=1) -> void:
	var span := maxi(absi(x-u),absi(y-v))
	for i in span+1:
		var t := float(i)/maxi(1,span)
		_r(roundi(lerpf(x,u,t)),roundi(lerpf(y,v,t)),px,px,tone)


func _p(tone: Color,points: Array) -> void:
	# Even-odd scan conversion, leaving horizontal borders to the adjoining row.
	var lo := 270
	var hi := 0
	for i in range(1,points.size(),2):
		lo = mini(lo,points[i])
		hi = maxi(hi,points[i])
	for y in range(lo,hi):
		var hits := PackedInt32Array()
		var j := points.size()-2
		for i in range(0,points.size(),2):
			var top: int = points[j+1]
			var end: int = points[i+1]
			if (top<=y and y<end) or (end<=y and y<top):
				hits.append(roundi(lerpf(points[j],points[i],float(y-top)/(end-top))))
			j = i
		hits.sort()
		for i in range(1,hits.size(),2):
			_r(hits[i-1],y,hits[i]-hits[i-1],1,tone)


func _glow(x: int,y: int,radius: int,hue: Color,amount: float) -> void:
	for dy in range(-radius,radius):
		for dx in range(-radius,radius):
			var d := dx*dx+dy*dy
			if d>=radius*radius or x+dx<0 or x+dx>=190 or y+dy<0 or y+dy>=270:
				continue
			var light := maxf(0.0,1.0-float(d)/(radius*radius))
			var strength := floorf(light*light*12.0)*amount/12.0
			_page.set_pixel(x+dx,y+dy,_page.get_pixel(x+dx,y+dy).lerp(hue,strength))


func _shop(district: int) -> void:
	for i in 12:
		_r(i*17,0,16,189,OAK.darkened(_random.randf_range(0.16,0.48)))
		for j in 3:
			_r(i*17+_random.randi_range(2,14),_random.randi_range(0,135),1,48,OAK)
	# Leaded, pointed window. Blue-grey daylight behind the figure.
	_p(VOID,[39,180,39,61,45,39,58,27,94,3,129,26,143,40,148,60,148,181])
	_p(Color("#45515d"),[47,167,47,62,52,43,65,30,94,10,124,30,136,44,141,62,141,167])
	for i in 7:
		var y := 51+i*12
		_r(48,y,92,10,Color("#414957").darkened(i*0.06))
	for i in range(-6,5):
		var x := 95+i*21
		for j in range(20,150):
			for side in [-1,1]:
				var k := x+roundi(j*0.56)*int(side)
				if k>47 and k<140 and j>15+absi(k-94):
					_r(k,j,2,1,DARK)
	_r(91,7,6,102,VOID)
	_r(97,7,1,64,OXBLOOD)
	_r(45,49,98,4,DARK)
	for x in [1,146]:
		_r(x-1,0,45,191,VOID)
		_r(x,10,42,181,DARK)
		for y in [46,88,130,172]:
			for j in 3:
				var n := _random.randi_range(0,4)
				var hue: Color = [TEAL,OXBLOOD,BRASS,PEWTER,CEDAR][(n+district)%5]
				_vial(x+6+j*13,y,4+n%2,10+n*3,hue.darkened(0.25))
			_r(x-2,y,45,7,OAK)
			_r(x-2,y,45,1,CEDAR)
			_r(x,y+2,33,1,OXBLOOD)
			_r(x-1,y+6,44,3,VOID)
		for k in [x-3,x+41]:
			_r(k,0,4,186,OAK)
			_r(k+2,0,1,186,OXBLOOD)
	# Ring hooks, rough beams and the two hanging chains.
	_r(0,0,190,6,VOID)
	_r(0,2,190,2,OXBLOOD)
	for x in [20,169]:
		for i in 10:
			_r(x,5+i*4,3,3,BRASS.darkened(0.36))
			_r(x+1,6+i*4,1,4,VOID)
	for x in [4,153]:
		_r(x,11,29,3,OXBLOOD)
		_r(x+3,12,3,1,HONEY)


func _vial(x: int,y: int,w: int,h: int,tone: Color) -> void:
	_r(x-w+1,y-h,w*2-2,h,tone.darkened(0.3))
	_r(x-w,y-h+2,w*2,h-4,tone)
	_r(x-2,y-h-5,5,5,tone)
	_r(x-3,y-h-6,7,2,BRASS)
	_r(x-2,y-h-8,5,2,OXBLOOD)
	_r(x-w+1,y-h+3,2,h-7,tone.lightened(0.34))
	_r(x-w+1,y-h+1,2,2,LIGHT)
	_r(x-w,y-5,w*2,2,tone.darkened(0.42))
	_r(x,y-4,w-1,1,tone.lightened(0.2))


func _merchant(district: int) -> void:
	var cloth: Array = CLOAK[district]
	# Hood and travelling mantle.
	_p(VOID,[13,207,20,163,38,142,48,132,45,112,51,85,55,62,74,37,95,28,112,31,
		136,57,152,105,148,134,171,154,186,207])
	_p(cloth[0],[18,201,25,163,53,133,48,113,59,63,77,40,96,31,111,34,133,59,148,107,143,137,165,155,177,202])
	_p(cloth[1],[20,196,30,159,58,137,66,145,67,166,45,190,36,199])
	_p(cloth[1],[56,132,49,112,56,77,61,61,78,40,98,31,113,36,135,66,140,90,114,65,92,63,65,105,66,130])
	_p(cloth[2],[54,112,56,80,66,60,82,43,93,40,72,57,67,76,62,89])
	_p(cloth[2],[77,72,85,48,104,36,118,47,99,44,91,54])
	_p(cloth[0],[114,39,129,61,129,75,122,56])
	_p(VOID,[58,117,68,83,83,66,100,52,120,72,136,102,136,129,119,149,91,158,65,143])
	# Dull piping, catches of spun gold, pairs of irregular stitches.
	_line(55,114,65,83,BRASS,2)
	_line(65,83,99,50,BRASS,2)
	_line(99,50,119,72,CEDAR,2)
	_line(119,72,139,105,OXBLOOD,2)
	for i in 8:
		_r(66+i*4,81-i*4,2,3,LIGHT)
		_r(55+i,110-i*3,1,1,HONEY)
	# Suspended bird-like brass mask. Its facets meet along the central ridge.
	_p(OAK,[64,110,74,85,84,78,100,84,116,77,131,89,133,106,123,127,100,151,78,134])
	_p(BRASS,[64,103,76,83,89,86,98,92,111,84,122,83,131,96,111,103,99,141,82,109])
	_p(HONEY,[66,101,76,84,87,87,96,95,78,90])
	_p(LIGHT,[69,97,75,85,83,87,75,88])
	_p(CEDAR,[101,93,119,83,128,91,115,89])
	_p(VOID,[71,99,79,94,89,97,96,103,80,106,74,104])
	_p(VOID,[106,103,113,96,124,95,127,101,119,105])
	_r(82,99,6,2,JADE)
	_r(116,99,5,2,JADE)
	_r(84,98,2,3,WICK)
	_r(117,98,2,3,WICK)
	_p(OXBLOOD,[71,105,86,110,93,128,82,123])
	_p(CEDAR,[77,110,86,111,90,121,83,118])
	_p(DARK,[112,108,129,103,120,123,102,139])
	_p(LIGHT,[93,99,99,94,103,106,99,142,94,125])
	_p(BRASS,[99,94,108,105,102,130,99,142])
	_p(OAK,[100,111,103,109,100,132])
	_line(72,109,80,123,HONEY)
	for side in [-1,1]:
		for i in 3:
			_r(99+int(side)*(14+i*3),112+i*2,1,4,VOID)
	# Layered wool collar and brass chain.
	_p(cloth[2],[22,177,31,157,56,136,59,139,46,157])
	_p(cloth[1],[53,122,79,147,123,141,144,120,140,142,123,164,91,175,71,162])
	_p(cloth[2],[54,130,81,149,116,144,136,137,108,154,81,158,62,148])
	_p(cloth[3],[57,134,79,150,90,151,71,149])
	_p(cloth[0],[71,158,85,166,126,153,107,166,80,170])
	_p(cloth[2],[128,152,142,136,150,146,138,160])
	_p(cloth[1],[144,145,163,159,176,184,167,183])
	_p(VOID,[69,164,100,183,127,163,137,199,70,205])
	for i in 16:
		var x := 55+i*5
		var y := 172-roundi(pow(absf(i-7.5)/7.5,1.55)*21)
		_r(x,y,4,4,CEDAR)
		_r(x,y,3,2,HONEY)
		_r(x+1,y+1,1,2,OAK)
	_p(BRASS,[95,165,104,175,95,188,86,175])
	_p(TEAL,[95,169,101,175,95,183,89,175])
	_r(93,172,3,2,LIGHT)
	# Folded sleeves and loosely curled fingers on the oak counter.
	for x in [39,115]:
		_r(x-6,181,44,22,VOID)
		_r(x-4,182,41,13,cloth[1])
		_r(x-2,184,37,4,cloth[2])
		_r(x-4,190,39,2,BRASS)
		for i in 4:
			var y := 194+absi(i-2)*2
			_r(x+i*7-1,y,8,11,OAK)
			_r(x+i*7,y-1,6,9,CEDAR)
			_r(x+i*7,y,5,3,HONEY)
			_r(x+i*7,y+5,4,2,OXBLOOD)


func _counter() -> void:
	_r(0,208,190,62,OAK)
	_r(0,208,190,2,CEDAR)
	for i in 95:
		var x := _random.randi_range(0,189)
		var y := _random.randi_range(211,269)
		_r(x,y,_random.randi_range(2,19),1,OXBLOOD if i%3 else DARK)
	_p(OXBLOOD,[36,213,144,213,180,270,11,270])
	_line(38,216,17,269,BRASS,2)
	_line(144,216,172,269,BRASS,2)
	for i in 13:
		var x := _random.randi_range(40,139)
		var y := _random.randi_range(215,234)
		_r(x-4,y,9,4,DARK)
		_r(x-4,y,8,3,BRASS)
		_r(x-3,y,6,1,LIGHT)
		_r(x,y+1,2,1,OXBLOOD)
	for i in 3:
		var x := 61+i*16
		var y := 222-3*absi(1-i)
		_r(x-2,y-2,24,34,VOID)
		_r(x,y,20,30,BRASS)
		_r(x+1,y+1,18,28,DARK)
		_p(BRASS,[x+10,y+4,x+18,y+15,x+10,y+26,x+2,y+15])
		_p(OAK,[x+10,y+7,x+15,y+15,x+10,y+23,x+5,y+15])
		_r(x+9,y+13,3,4,HONEY)
	_vial(157,236,9,24,TEAL)
	_vial(176,245,7,19,OXBLOOD)
	_vial(32,247,8,22,PEWTER)
	_r(0,257,190,13,DARK)
	_r(0,257,190,2,CEDAR)
	_r(0,261,190,1,OAK)


func _scales() -> void:
	_r(148,208,30,4,VOID)
	_r(148,206,30,3,BRASS)
	_r(154,203,19,3,CEDAR)
	_r(162,139,4,66,BRASS)
	_r(162,140,1,61,LIGHT)
	_line(144,150,181,143,BRASS,2)
	_p(HONEY,[164,135,168,144,164,152,159,144])
	_r(162,142,3,4,OXBLOOD)
	for i in 2:
		var x := 145+i*35
		var y := 150-i*7
		_line(x,y,x-10,y+28,BRASS)
		_line(x,y,x+9,y+28,HONEY)
		_line(x,y,x,y+28,CEDAR)
		_p(BRASS,[x-10,y+28,x+10,y+28,x+6,y+33,x-6,y+33])
		_r(x-10,y+28,20,1,LIGHT)
		_r(x-5,y+32,11,1,OXBLOOD)


func _candle(x: int,y: int,h: int) -> void:
	var top := y-h
	_r(x-6,y-4,13,6,CEDAR)
	_r(x-7,y-4,15,2,HONEY)
	_r(x-4,top,9,h-4,BRASS)
	_r(x-3,top,5,h-6,LIGHT)
	_r(x-4,top,9,3,WICK)
	_r(x-2,top+2,2,12,WICK)
	_r(x,top-8,1,9,DARK)
	_p(HONEY,[x,top-3,x-4,top-9,x-2,top-13,x+3,top-20,x+2,top-13,x+4,top-8])
	_p(WICK,[x,top-4,x-2,top-9,x+2,top-16,x+1,top-11,x+3,top-7])

# The three keepers belong to one masked guild. A blacksmith's hammered
# rivets, river pilot's compass and apothecary's sprigs distinguish their stalls.
func _regalia(district: int) -> void:
	match district:
		0:
			for i in 7:
				var y := 63+absi(3-i)*4
				_r(79+i*6,y,4,5,OXBLOOD)
				_r(80+i*6,y,3,3,BRASS)
				_r(80+i*6,y,2,1,LIGHT)
			_p(BRASS,[94,70,102,70,100,76,96,76])
			_r(96,73,4,8,CEDAR)
			_r(95,80,6,1,HONEY)
		1:
			_line(61,84,83,63,HONEY)
			_line(116,68,136,95,BRASS)
			_p(BRASS,[99,47,103,60,111,65,102,68,99,78,96,68,87,65,96,60])
			_p(TEAL,[99,54,103,65,99,71,95,65])
			_line(98,58,98,66,JADE)
			for x in [61,133]:
				_r(x,108,1,24,BRASS)
				_p(JADE,[x,125,x+4,130,x,139,x-4,130])
				_r(x-1,129,2,5,TEAL)
			for j in 3:
				var y := 15+j*5
				_line(1,y,40,y+14,CEDAR)
				_line(4,y,39,y+13,BRASS)
		2:
			for side in [-1,1]:
				var a := int(side)
				_line(99,71,99+31*a,46,BRASS)
				for i in 4:
					var x := 99+int(side)*(9+6*i)
					var y := 66-i*5
					_p(TEAL,[x,y,x-2*a,y-11,x+2*a,y-7])
					_p(JADE,[x,y,x+7*a,y,x+9*a,y-3,x+4*a,y-3])
			_r(93,66,13,6,BRASS)
			_r(96,65,8,5,Color("#bb7893"))
			_r(99,65,3,2,WICK)
			for x in [14,162]:
				_line(x,0,x+7,71,TEAL)
				for i in 8:
					var y := 10+i*7
					var side := -1 if i%2 else 1
					_p(TEAL,[x+i,y,x+i+9*side,y+2,x+i+9*side,y+11])
					_line(x+i+2*side,y+1,x+i+7*side,y+6,JADE)
