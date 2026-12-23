extends RefCounted

# One two-block print per catalogue entry. The first noun is the main
# silhouette, the second the small marginal illustration behind it.
const PLATES := [
	# Common, 1–200
	"flame.tower hand.crystal bell.wave candle.spark chimney.moon coal.flame mirror.sun window.crystal logs.spark candle.key",
	"drain.boot drop.leaf swirl.fish ring.drop parasol.rain wave.horn stone.wave cup.wave oil.drop flask.crack",
	"line.shirt rail.crow boot.stone hand.wall hood.moon glove.scale arch.boot handle.wall sole.nail feather.boot",
	"swirl.tower mill.gust door.gust willow.swirl boot.crack arrow.boot wing.swirl kite.page parasol.gust stairs.wind",
	"prism.stone brick.wall shield.hammer nail.chain wall.crack hinge.drop handle.hand thread.needle boot.shield tooth.coin",
	"trap.moon bell.chain stone.ear horn.crow page.wing hand.wave bell.thread harp.moon harp.crack paw.moon",
	"coat.drop window.moon cloth.door bag.sand sun.tower sole.gust hat.crow lamp.hood cloak.wall hood.wind",
	"thread.pin eye.moon compass.crow map.crack sign.boot page.door bars.eye window.hood sign.key hourglass.moon",
	"band.cross cup.herb sweet.drop shield.thread glove.pin bag.flame jar.cross cloth.drop lungs.herb heart.needle",
	"shield.spark hand.arrow trench.wall roof.shield spear.boot cloak.shield lamp.sun door.hood fence.arrow coat.rain",
	"brush.wall page.drop flag.moon sign.chain key.crystal book.ink frame.eye badge.hat ruler.needle book.flame",
	"seed.moon rose.rain quill.thorn knot.leaf leaf.sun leaf.ear bloom.wind reeds.thread moss.stone roots.stone",
	"spark.coal ruler.flame flame.arrow fan.eye brick.crystal scale.sand ruler.spark spark.hand rain.crystal shirt.gust",
	"mail.key wheel.thread coin.hand gear.hourglass horn.flag scale.wall ladder.key ring.needle nail.ruler boot.arrow",
	"bag.wave candle.ash clock.needle road.clock frame.hood hourglass.hand boot.clock map.hourglass crack.clock bag.sign",
	"brush.wind band.mirror eye.boot mirror.crack lantern.eye hand.moon tree.ink sun.stone flask.eye window.leaf",
	"glove.moon coin.sun rope.knot letter.seal bell.jar chair.moon chest.key arch.crystal line.bell shirt.crow",
	"pillar.ink paper.rain logs.moss sand.leaf barrel.nail ladder.crack rose.page wall.nail drain.rain horn.crack",
	"lamp.pillar ash.moon sign.roof horn.ear glove.crack button.wheel clock.bell moon.spark ring.key nail.ink",
	"sole.leaf lantern.chain knot.boot pin.thread chair.tree parasol.hood coal.wind needle.arrow sign.hourglass wall.brick",
	# Rare, 201–275
	"lamp.road prism.sun sun.stage brazier.wing mirror.arrow chain.crystal crystal.roof well.crystal lungs.crystal crack.ice",
	"gate.wave swirl.drain wave.drop rain.cloth wall.wave wing.stairs rope.hand sole.arrow rail.stairs door.key",
	"arch.wind stone.wind rail.boot lock.wind window.sun bridge.hammer fence.shield ring.chain hammer.wall track.arrow",
	"helmet.hood dome.ear bell.horn knot.horn tower.bell boot.sole ghost.moon shop.clock coat.hood cloak.sand",
	"eye.tower compass.boot book.key ruler.roof quill.eye band.hand heart.sun bucket.drop jar.flame lungs.clock",
	"wall.book window.mirror spear.shield scale.arrow roof.dome vine.sun seed.wall tree.moon rose.trap bloom.ash",
	"sign.spark bridge.spark horn.spark track.wheel lever.gear lock.clock clock.hourglass paper.clock gear.arrow harp.clock",
	# Last five rare, then epics
	"flame.horn ear.letter badge.hood letter.hand flag.dome tree.lantern window.day sun.ash bridge.crystal rose.ice",
	"badge.crystal gate.gear roof.wing wave.hood arch.trench door.compass wall.harp horn.tower frame.ghost letter.moon",
	"cloth.arrow map.earth mirror.clock scale.wind lungs.boot dome.shield shield.ghost heart.bell roots.chain tree.hammer",
	# Last five epics, then uniques
	"bolt.road press.wall chest.clock harp.hourglass moon.tower arch.moon bridge.wave road.book wall.moon eye.gear",
	"brazier.gear hood.staff tree.crown bridge.ghost gate.hood scales.crown ice.eye tower.scale stairs.hourglass hood.key",
	# Legendary, 321–330
	"eclipse.crown tower.earth dome.wave gate.sun moon.city harp.bolt bell.eclipse eclipse.tower gate.wall heart.ash",
]

const INK := Color("#1b1a1b")
const BONE := Color("#dfce9f")
const OXIDE := Color("#70463b")
const PEWTER := Color("#8e8878")
const WIDTH := 22
const HEIGHT := 36

var image := Image.create_empty(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
var origin := Vector2(0, 1)
var scale := 1.0
var key: Color
var body: Color
var wash: Color
var light: Color
var accent: Color


static func make(id: int, effect: String, color: Color) -> ImageTexture:
	var plate := new()
	var pair: PackedStringArray = PLATES[(id - 1) / 10].split(" ")[(id - 1) % 10].split(".")
	plate._print(id, pair, color, effect == "fire" or effect == "spark")
	return ImageTexture.create_from_image(plate.image)


func _print(id: int, pair: PackedStringArray, tint: Color, warm: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 1847
	var stock := Color("#ad9973").lerp(tint, 0.18)
	var metal := PEWTER.lerp(tint, 0.35)
	var night := (id * 7 + id / 5) % 9 < 4
	var field := stock if not night else Color("#433d39").lerp(tint, 0.10)
	var stain := field.lerp(INK, 0.40)
	image.fill(INK)
	for y in range(1, 35):
		for x in range(1, 21):
			var edge := mini(mini(x, 21-x), mini(y, 35-y))
			var wear := rng.randf_range(0.0, 0.11) + (0.2 if edge == 1 else 0.0)
			# Press marks run with the grain. Keep the interior clear.
			if edge < 4 and (x + y * 2 + id) % 5 == 0:
				wear += 0.25
			var grain := field.lerp(INK, wear + smoothstep(22, 33, y) * 0.44)
			image.set_pixel(x, y, grain)
	# The marginalia are printed in faded ink above an uneven cut-line.
	key = stain if not night else metal.darkened(0.18)
	body = key.lerp(field, 0.28)
	wash = field
	light = key
	accent = metal
	var side := id % 3
	origin = Vector2([0, 11, 5][side], -1)
	scale = 0.46
	_carve(pair[1])
	origin = Vector2(0, 3 if side == 2 else 2)
	scale = 1.0
	key = INK
	body = Color("#51443a").lerp(tint, 0.12) if not night else metal
	wash = stain if not night else field
	light = BONE.lerp(tint, 0.15)
	accent = OXIDE.lerp(tint, 0.50 if warm else 0.38) if not night else tint.lerp(BONE, 0.26)
	_carve(pair[0])
	# Leave a few hairline cut marks in the broad printed areas.
	for y in range(10, 29):
		for x in range(3, 19):
			if (x + y * 2 + id) % 7 == 0 and image.get_pixel(x, y).to_rgba32() == body.to_rgba32():
				image.set_pixel(x, y, body.lerp(key, 0.26))
	# Worn corners, one or two bindings, and a small impressed seal.
	origin = Vector2.ZERO
	for y in [0, 35]:
		for x in [0, 21]:
			image.set_pixel(x, y, Color.TRANSPARENT)
			var dx := 1 if x == 0 else -1
			var dy := 1 if y == 0 else -1
			if rng.randf() < 0.55:
				image.set_pixel(x, y + dy, Color.TRANSPARENT)
				image.set_pixel(x + dx, y, Color.TRANSPARENT)
			if rng.randf() < 0.48:
				_line(x + dx, y + dy * 4, x + dx * 4, y + dy, metal)
				_dot(x + dx * 2, y + dy * 2, BONE)
	for i in rng.randi_range(1, 3):
		var x := 0 if rng.randf() > 0.5 else 21
		var y := rng.randi_range(5, 30)
		image.set_pixel(x, y, Color.TRANSPARENT)
		_dot(1 if x == 0 else 20, y, INK)
	for x in range(3, 19):
		if rng.randf() > 0.16:
			_dot(x, 31, INK)
		if rng.randf() > 0.34:
			_dot(x, 32, metal.darkened(0.28))
	var seal := [5, 10, 16][id % 3] as int
	_disk(seal, 31, 2, INK)
	_disk(seal, 31, 1, Color("#904b37") if id <= 200 else metal)
	_dot(seal, 30, BONE)
	for i in [201, 276, 306, 321]:
		if id >= i:
			_dot(4 + [201, 276, 306, 321].find(i) * 4, 2, BONE)


func _dot(x: int, y: int, c: Color) -> void:
	var p := Vector2i((origin + Vector2(x, y) * scale).round())
	if p.x > 0 and p.x < WIDTH - 1 and p.y > 0 and p.y < HEIGHT - 1:
		image.set_pixelv(p, c)


func _line(x: int, y: int, u: int, v: int, c: Color) -> void:
	var n := maxi(1, maxi(absi(u - x), absi(v - y)))
	for i in n + 1:
		_dot(roundi(lerpf(x, u, float(i)/n)), roundi(lerpf(y, v, float(i)/n)), c)


func _path(points: Array, c: Color) -> void:
	for i in range(2, points.size(), 2):
		_line(points[i-2], points[i-1], points[i], points[i+1], c)


func _disk(x: int, y: int, r: int, c: Color) -> void:
	for h in range(-r, r + 1):
		var w := roundi(sqrt(r * r - h * h))
		_line(x-w, y+h, x+w, y+h, c)


func _box(x: int, y: int, w: int, h: int, c: Color) -> void:
	for i in h:
		_line(x, y+i, x+w-1, y+i, c)


func _panel(x: int, y: int, w: int, h: int) -> void:
	_box(x, y, w, h, key)
	_box(x+1, y+1, w-2, h-2, body)
	_line(x+1, y+1, x+w-2, y+1, light)


func _ray(x: int, y: int, r: int) -> void:
	for i in 8:
		var dir := Vector2.from_angle(TAU * i / 8.0)
		var a := Vector2i((dir * 3.0).round())
		var b := Vector2i((dir * (r if i % 2 == 0 else r - 2)).round())
		_line(x+a.x, y+a.y, x+b.x, y+b.y, accent)


func _carve(subject: String) -> void:
	match subject:
		"flame", "brazier", "candle", "lamp", "lantern":
			if subject == "lamp" or subject == "lantern":
				_path([4,10,10,4,17,10,15,21,6,21,4,10,17,10], key)
				_box(6, 10, 10, 11, key)
				_line(7,11,7,18,light)
				_line(14,11,14,18,light)
				_panel(7,21,8,3)
				_box(9,24,3,4,key)
			elif subject == "candle":
				_panel(7,14,7,12)
				_line(9,15,9,20,light)
				_line(6,26,15,26,key)
				_ray(10,10,7)
			else:
				_disk(10,16,7,key)
				_path([4,17,4,10,7,13,10,5,11,13,16,9,16,17],key)
				_box(7,12,8,5,key)
				_ray(10,13,9)
				_panel(4,21,14,3)
				_line(8,24,6,26,key)
				_line(13,24,15,26,key)
			var y := 13 if subject == "candle" else 19
			var h := 7 if subject in ["candle","lamp","lantern"] else 13
			for i in h:
				var x := 10 + roundi(sin(i * 0.6))
				var w := roundi(3.2 * sin(pow(float(i+1)/h,0.6) * PI))
				_line(x-w,y-i,x+w,y-i,accent)
				if i < h * 0.58:
					_line(10,y-i,10+w/2,y-i,light)
		"bell":
			_disk(10,7,2,key)
			_disk(10,14,5,key)
			_box(5,14,11,6,key)
			_box(4,18,13,3,key)
			_panel(3,20,15,3)
			_disk(10,24,2,key)
			_path([7,17,8,12,10,11],light)
			_line(6,18,14,18,accent)
			for x in [2,18]:
				_line(x,12,x,16,accent)
		"hand", "glove", "paw":
			_disk(10,18,6,key)
			_box(7,21,7,6,key)
			for i in 4:
				var x := 5 + i * 3
				var h: int = [9,6,7,10][i]
				_disk(x,h,1,key)
				if subject != "paw":
					_box(x,h,2,10,key)
					_line(x,h+1,x,15,body)
			_path([14,20,18,11,16,13,12,18],key)
			_path([6,17,10,19,13,16],accent)
			if subject == "glove":
				_panel(5,23,11,4)
			if subject == "hand":
				_line(9,22,11,18,light)
				_ray(10,17,6)
		"boot", "sole":
			if subject == "sole":
				_disk(11,12,5,key)
				_box(8,15,7,5,key)
				_panel(7,20,7,6)
				for i in 3:
					_line(8,10+i*3,13,8+i*3,body)
			else:
				_panel(9,6,8,4)
				_box(9,10,7,12,key)
				_box(6,18,10,6,key)
				_disk(5,21,3,key)
				_box(4,22,13,3,key)
				for y in [11,14,17]:
					_line(9,y,13,y-1,accent)
				_line(3,22,15,22,body)
				_line(11,24,12,24,wash)
		"hood", "ghost", "cloak", "helmet", "coat", "shirt":
			_disk(10,11,5,key)
			_box(5,11,11,8,key)
			for y in range(15,27):
				var w := 5 + (y-15)/3
				_line(10-w,y,10+w,y,key)
			_path([6,14,8,10,10,9,14,13,14,16],body)
			_box(8,13,2,1,light)
			_dot(12,13,light)
			_path([9,19,6,20,4,25],body)
			_path([12,19,14,22,15,25],accent)
			if subject == "helmet":
				_panel(4,10,13,5)
				_line(6,13,14,13,key)
			elif subject in ["coat","shirt","cloak"]:
				_box(4,5,13,10,wash)
				_path([5,13,8,9,10,11,13,9,15,13,18,15,18,21],key)
				_line(8,11,12,25,light)
				_line(13,11,9,17,body)
			elif subject == "ghost":
				for x in range(4,17,3):
					_line(x,27,x+1,23,wash)
		"ear", "heart", "lungs":
			for x in [7,13]:
				_disk(x,13,5,key)
				_disk(x,13,3,accent)
			for i in 11:
				var w := 7 - i * 7 / 10
				_line(10-w,15+i,10+w,15+i,key)
				if i < 8:
					_line(11-w,15+i,9+w,15+i,accent)
			_path([4,13,5,11,7,10],light)
			if subject == "lungs":
				_box(9,5,3,20,wash)
				_path([5,18,10,11,15,18],key)
				_line(10,5,10,13,key)
			if subject == "ear":
				_path([6,14,9,10,13,12,13,16,10,17,10,20],key)
		"eye", "mirror", "frame":
			if subject == "eye":
				_ray(10,15,10)
				for i in 17:
					var h := roundi(5.5*sin(i*PI/16))
					_line(2+i,15-h,2+i,15+h,key)
					if h>1:
						_line(2+i,17-h,2+i,14+h,light)
				_disk(10,15,4,accent)
				_disk(10,15,2,key)
				_dot(9,14,light)
			else:
				_panel(4,6,13,16)
				_box(6,8,9,12,key)
				_line(8,9,6,13,light)
				_line(13,10,7,17,body)
				_box(9,22,3,5,key)
				if subject == "frame":
					_disk(10,13,2,accent)
					_box(8,15,5,5,body)
		"tree", "willow", "roots", "vine", "herb", "leaf", "rose", "bloom", "reeds", "moss", "seed", "thorn":
			_path([6,25,9,23,11,14,9,9,12,6],key)
			_path([10,16,6,14,4,11],key)
			_path([10,19,16,15,17,12],key)
			for y in [12,16,20]:
				_line(11,y,14,y-3,body)
				_line(9,y+1,6,y-2,body)
			if subject in ["tree","willow","roots","vine","thorn"]:
				_box(9,13,3,11,key)
				for x in [3,7,14,17]:
					_line(10,22,x,26,key)
					_line(x,7,x if subject == "willow" else 10,16,key)
					if subject == "tree":
						_disk(x,10,3,body)
			elif subject in ["rose","bloom","moss","seed"]:
				_disk(10,11,6,key)
				for i in 6:
					_disk(10+roundi(cos(i*PI/3)*3),11+roundi(sin(i*PI/3)*3),2,accent if subject == "rose" else body)
				_disk(10,11,2,light)
				_dot(10,11,key)
			else:
				for x in [4,8,13,16]:
					_line(10,24,x,7,key)
					_line(x,6,x,11,accent)
					_line(x+1,7,x+1,9,key)
		"arch", "dome", "window", "door", "gate", "bars", "shop", "tower", "city", "chimney":
			_disk(10,14,7,key)
			_box(3,14,15,12,key)
			_disk(10,15,5,body)
			_box(5,15,11,11,body)
			if subject in ["tower","city","chimney"]:
				_box(3,7,15,4,key)
				for x in [3,9,15]:
					_box(x,4,3,4,key)
					_box(x+1,12,1,4,light)
				_box(8,20,5,6,key)
			elif subject in ["arch","dome"]:
				_disk(10,17,4,wash)
				_box(6,17,9,9,wash)
				_line(10,5,10,11,accent)
				_line(4,15,4,21,light)
			else:
				for x in range(6,16,3):
					_line(x,12,x,24,key)
				for y in [15,22]:
					_line(4,y,16,y,key)
				if subject == "window":
					_line(10,9,10,24,light)
					_box(2,25,17,2,key)
				else:
					_disk(13,18,1,light)
					if subject == "shop":
						_box(2,12,17,3,accent)
		"shield", "badge", "tooth", "lock":
			_path([3,10,10,6,17,10],key)
			_panel(3,10,15,9)
			for i in 8:
				_line(3+i,18+i,17-i,18+i,key)
				if i<6:
					_line(5+i,18+i,15-i,18+i,body)
			if subject == "lock":
				_disk(10,15,2,key)
				_line(10,15,10,21,key)
			else:
				_box(9,9,3,13,accent)
				_box(5,13,11,3,accent)
				_line(10,11,10,20,light)
				_line(7,14,13,14,light)
		"clock", "wheel", "gear", "compass", "coin", "button", "ring", "handle", "swirl", "seal":
			_disk(10,16,8,key)
			_disk(10,16,6,body)
			if subject in ["ring","handle","swirl"]:
				_disk(10,16,4,wash)
				_line(5,13,8,10,light)
				if subject == "handle":
					_panel(8,5,5,8)
				elif subject == "swirl":
					_path([15,12,10,13,8,15,8,17,10,18,12,16],accent)
			elif subject in ["coin","seal","button"]:
				_disk(10,16,5,accent)
				_path([12,12,8,12,8,16,12,16,12,20,8,20],key)
				_line(10,11,10,21,light)
			else:
				_ray(10,16,8)
				_disk(10,16,4,body)
				if subject == "compass":
					_path([6,22,9,14,15,9,11,18,6,22],key)
					_line(6,22,14,10,light)
				elif subject == "clock":
					_path([10,10,10,16,14,18],key)
					_panel(8,5,5,4)
				else:
					for i in 6:
						_line(10,16,10+roundi(cos(i*PI/3)*6),16+roundi(sin(i*PI/3)*6),key)
					_disk(10,16,2,light)
		"moon", "eclipse", "sun", "day", "spark":
			_ray(10,15,10)
			_disk(10,15,6,key)
			_disk(10,15,5,accent)
			if subject == "eclipse":
				_disk(10,15,4,key)
			elif subject == "moon":
				_disk(12,13,5,wash)
			else:
				_disk(10,15,3,light)
				_dot(10,15,accent)
		"bolt", "crack", "hinge", "lever":
			_path([15,5,4,17,10,17,6,27,17,12,11,12,15,5],key)
			_path([12,9,7,15,13,14,9,22],accent)
			_line(9,14,12,14,light)
		"hammer", "needle", "nail", "key", "spear", "arrow", "pin", "staff", "ruler", "cross", "brush":
			for i in 3:
				_line(4+i,25,14+i,8,key)
			_line(6,23,14,9,body)
			match subject:
				"key", "pin":
					_disk(14,10,5,key)
					_disk(14,10,3,accent)
					_disk(14,10,2,wash)
					_path([5,22,9,25,10,23,8,21,10,19,12,20],key)
				"arrow", "spear", "brush":
					_path([7,12,17,6,16,17,14,12,7,12],key)
					_line(14,11,16,8,light)
					_path([3,20,4,25,9,26],accent)
				"ruler":
					for i in 5:
						_line(7+2*i,22-3*i,10+2*i,23-3*i,accent)
				_:
					_line(8,6,18,12,key)
					_line(8,7,18,13,key)
					if subject == "hammer" or subject == "cross":
						_line(7,9,17,15,body)
						_line(7,10,17,16,key)
		"line":
			_path([2,9,10,12,18,9],key)
			_box(5,11,4,8,body)
			_box(10,12,6,10,key)
			_line(12,12,12,18,accent)
			_dot(7,10,light)
		"chain", "thread", "rope", "knot":
			for i in 4:
				var x := 6 + (i%2)*6
				var y := 9+i*5
				_disk(x,y,4,key)
				_disk(x,y,2,wash)
				_line(6,y+1,12,y-1,accent)
			_line(4,8,16,25,body)
		"jar", "flask", "bucket", "oil", "bag", "barrel", "cup", "well":
			_disk(10,19,7,key)
			_disk(10,19,5,body)
			if subject in ["barrel","cup","bucket","well"]:
				_panel(4,11,13,14)
				_line(4,15,16,15,key)
				_line(4,22,16,22,key)
				if subject == "cup":
					_path([16,14,19,14,19,19,16,20],key)
			else:
				_box(7,9,7,5,key)
				_panel(6,7,9,3)
				_disk(10,21,3,accent)
				_line(6,18,8,15,light)
		"paper", "page", "book", "map", "mail", "letter", "sign":
			_panel(3,8,15,16)
			if subject in ["letter","mail"]:
				_path([3,10,10,17,17,10],key)
				_disk(10,17,2,accent)
			elif subject == "map":
				_path([5,20,8,18,7,14,12,15,14,11],light)
				_path([12,11,16,15,14,13,16,11,12,15],key)
			else:
				for i in 4:
					_line(6,12+i*3,14-i%2*3,12+i*3,key)
				if subject == "sign":
					_line(6,4,6,8,key)
					_line(14,4,14,8,key)
				if subject == "book":
					_box(4,8,2,17,accent)
		"hourglass", "scale", "scales":
			if subject == "hourglass":
				_panel(3,5,15,3)
				_panel(3,24,15,3)
				_path([5,8,5,11,15,20,15,24],key)
				_path([15,8,15,11,5,20,5,24],key)
				for i in 4:
					_line(7+i,10+i,13-i,10+i,accent)
					_line(7+i,23-i,13-i,23-i,accent)
				_line(10,13,10,20,key)
			else:
				_box(9,6,3,19,key)
				_line(3,12,17,8,key)
				_panel(6,24,9,3)
				for x in [5,15]:
					var y := 15 if x > 10 else 19
					_path([x-3,y,x,y-7,x+3,y,x-3,y],key)
					_line(x-2,y+1,x+2,y+1,accent)
		"prism", "crystal", "ice", "kite", "drop", "ink", "sweet":
			for i in 20:
				var w := roundi(7 * (1.0 - absf(i-10) / 10.0))
				_line(10-w,6+i,10+w,6+i,key)
				if w>1:
					_line(11-w,6+i,10,6+i,accent)
					_line(10,6+i,9+w,6+i,body)
			_line(10,8,10,23,light)
			if subject in ["drop","ink","sweet"]:
				_disk(10,19,6,key)
				_disk(10,19,4,body)
				_line(7,19,8,17,light)
			else:
				_line(4,16,16,16,key)
		"wave", "wind", "gust", "rain", "fish":
			for i in range(3):
				var y := 11+i*5
				_path([2,y,6,y-2,12,y+1,16,y,18,y-3,16,y-4],key)
				_path([3,y+1,6,y,12,y+3,17,y+1],accent)
		"feather", "quill", "wing", "crow":
			_path([3,26,9,16,16,7],key)
			for i in 6:
				var x := i*2+4
				var y := 20-i*2
				_line(x,y,x+1,y-6,key)
				_line(x+1,y,x+2,y-5,body)
				_line(x,y,x+5,y-1,key)
			_line(5,23,16,8,light)
		"wall", "brick", "earth":
			for row in 3:
				for col in 2:
					_panel(2+8*col+row%2,10+5*row,8,5)
		"logs":
			for y in [13,18,23]:
				for i in 5:
					_line(5,y-i,16,y-i-3,key if i == 0 or i == 4 else body)
				_disk(5,y-2,2,key)
				_disk(5,y-2,1,accent)
		"road", "trench":
			for i in 18:
				var w := 1 + i * 8 / 17
				_line(10-w,9+i,10+w,9+i,key)
				if i%3 != 0:
					_line(11-w,9+i,9+w,9+i,body)
			_line(9,11,4,24,light)
		"drain":
			_disk(10,15,8,key)
			for x in range(4,17,3):
				_line(x,12,x,18,body)
			_path([5,20,10,18,15,20],accent)
			_path([3,24,8,22,14,24,18,23],key)
		"ladder", "track", "stairs", "rail", "fence", "bridge":
			for x in [5,14]:
				_box(x,7,2,20,key)
			for y in range(9,26,4):
				_line(6,y,14,y,key)
				_line(7,y+1,13,y+1,accent)
			if subject == "stairs":
				for i in 4:
					_box(3+i*4,22-i*4,5,4,key)
		"flag", "cloth", "band":
			_box(4,5,2,22,key)
			for x in 13:
				var y := roundi(9-sin(x*0.48)*2)
				_line(6+x,y,6+x,y+9,key)
				_line(6+x,y+2,6+x,y+7,accent)
			_line(9,10,9,14,light)
		"harp", "horn":
			if subject == "harp":
				_path([4,7,4,20,9,25,16,25,16,6,11,11,4,7],key)
				for i in range(6,16,2):
					_line(i,11,i,21,body)
			else:
				_disk(10,17,8,key)
				_disk(8,14,6,wash)
				_path([14,15,13,7,18,12,14,15],accent)
				_path([8,21,12,21,15,18],light)
		"crown":
			_path([3,9,7,14,10,7,14,14,18,9,16,21,5,21,3,9],key)
			_panel(4,17,14,5)
			_disk(10,17,2,accent)
		"mill":
			_box(10,14,2,13,key)
			for i in 4:
				var d := Vector2i(Vector2.RIGHT.rotated(i*PI/2).round())
				var n := Vector2i(-d.y, d.x)
				for j in 4:
					_line(10,15,10+7*d.x+j*n.x,15+7*d.y+j*n.y,key if j == 0 else body)
			_disk(10,15,2,key)
			_dot(10,15,light)
		"hat":
			_panel(5,9,11,11)
			_box(3,19,15,3,key)
			_box(6,16,9,2,accent)
			_line(14,15,18,7,key)
		"fan":
			for i in range(0, 15):
				var dir := Vector2.UP.rotated((i-7)*0.14)
				_line(10,24,10+roundi(dir.x*11),24+roundi(dir.y*15),key if i%3==0 else accent)
			_disk(10,24,2,key)
		"parasol", "roof":
			_disk(10,16,8,key)
			_box(2,16,17,9,wash)
			_line(2,16,18,16,key)
			_line(10,6,10,16,accent)
			if subject == "parasol":
				_path([10,16,10,25,8,26,6,24],key)
			_path([5,14,10,9,15,14],body)
		"trap":
			for y in [12,19]:
				_panel(3,y,15,3)
				for x in range(4,18,3):
					_line(x,y,x+1,y+(4 if y==12 else -3),key)
			_path([3,20,8,25,12,24,16,27],accent)
		"pillar":
			_panel(4,6,13,4)
			_panel(7,10,7,14)
			_panel(4,24,13,3)
			_line(9,11,9,22,light)
		"chest", "chair", "press", "stage":
			_panel(5,7,11,14)
			_panel(3,18,15,5)
			for x in [4,15]:
				_box(x,23,2,4,key)
			_box(9,18,3,4,accent)
		"ash", "sand":
			for i in 12:
				var x := 4 + i * 17 % 13
				var y := 6 + i * 19 % 17
				_line(x,y,x+1,y+1,key)
			_path([2,25,8,21,12,22,15,21,18,25,2,25],key)
		"stone", "coal":
			for p in [Vector3i(6,19,4),Vector3i(13,19,5),Vector3i(11,12,4)]:
				_disk(p.x,p.y,p.z,key)
				_line(p.x-2,p.y-1,p.x+1,p.y-2,accent)
