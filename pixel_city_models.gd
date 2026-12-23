extends RefCounted

const BOW_TIP := Vector3(0,0.246,0.086)

var forms: Dictionary


func _init() -> void:
	forms = {
		"lamp": _lamp(), "barrel": _barrel(), "warden": _warden(),
		"bridge_guard": _bridge_guard(), "bell_keeper": _bell_keeper(),
		"brigand": _brigand(), "archer": _archer(), "sentinel": _sentinel(),
	}


func faces_for(model_name: String) -> Array[Dictionary]:
	return forms[model_name]


func _rings(faces: Array[Dictionary], center: Vector2, rings: Array[Vector3],
		color: Color, sides: int, phase := 0.0, lit := false, joint := "", pivot := Vector3.ZERO) -> void:
	var layers: Array[PackedVector3Array] = []
	for ring in rings:
		var layer := PackedVector3Array()
		for side in sides:
			var angle := phase + TAU * side / sides
			layer.append(Vector3(center.x + sin(angle) * ring.y, ring.x, center.y + cos(angle) * ring.z))
		layers.append(layer)
	for level in range(layers.size() - 1):
		for side in sides:
			var next := (side + 1) % sides
			var tone := 1.0 if side % 3 != 1 else 0.89
			_face(faces, [layers[level][side], layers[level][next],
				layers[level + 1][next], layers[level + 1][side]], color * Color(tone, tone, tone), lit, joint, pivot)
	_face(faces, layers.back(), color.lightened(0.07), lit, joint, pivot)
	var underside := layers[0].duplicate()
	underside.reverse()
	_face(faces, underside, color.darkened(0.31), lit, joint, pivot)


func _face(faces: Array[Dictionary], vertices: PackedVector3Array, color: Color,
		lit := false, joint := "", pivot := Vector3.ZERO) -> void:
	faces.append({"points": vertices, "color": color, "lit": lit, "joint": joint, "pivot": pivot})


func _square(faces: Array[Dictionary], center: Vector2, bottom: float, top: float,
		width: float, depth: float, color: Color, lit := false) -> void:
	_rings(faces, center, [Vector3(bottom, width * 0.7071, depth * 0.7071),
		Vector3(top, width * 0.7071, depth * 0.7071)], color, 4, PI / 4.0, lit)


func _lamp() -> Array[Dictionary]:
	var faces: Array[Dictionary] = []
	var iron := Color("#494547")
	var bronze := Color("#737164")
	_rings(faces, Vector2.ZERO, [
		Vector3(0.0, 0.049, 0.049), Vector3(0.035, 0.047, 0.047),
		Vector3(0.078, 0.025, 0.025), Vector3(0.116, 0.019, 0.019)
	], iron, 7)
	_rings(faces, Vector2.ZERO, [
		Vector3(0.11, 0.014, 0.014), Vector3(0.50, 0.011, 0.011),
		Vector3(0.62, 0.021, 0.021)
	], iron, 6)
	_rings(faces, Vector2.ZERO, [
		Vector3(0.14, 0.023, 0.023), Vector3(0.16, 0.023, 0.023)
	], bronze, 6)
	_rings(faces, Vector2.ZERO, [
		Vector3(0.575, 0.025, 0.025), Vector3(0.618, 0.057, 0.057),
		Vector3(0.642, 0.056, 0.056)
	], bronze, 4, PI / 4)
	_rings(faces, Vector2.ZERO, [
		Vector3(0.645, 0.043, 0.043), Vector3(0.755, 0.054, 0.054)
	], Color("#e6ae69"), 4, PI / 4, true)
	for x in [-0.039, 0.039]:
		for z in [-0.039, 0.039]:
			_square(faces, Vector2(x, z), 0.635, 0.767, 0.016, 0.016, iron)
	_rings(faces, Vector2.ZERO, [
		Vector3(0.758, 0.071, 0.071), Vector3(0.78, 0.071, 0.071),
		Vector3(0.84, 0.024, 0.024), Vector3(0.87, 0.011, 0.011)
	], bronze, 4, PI / 4)
	return faces


func _barrel() -> Array[Dictionary]:
	var faces: Array[Dictionary] = []
	_rings(faces, Vector2.ZERO, [
		Vector3(0.0, 0.086, 0.086), Vector3(0.046, 0.101, 0.101),
		Vector3(0.16, 0.108, 0.108), Vector3(0.25, 0.089, 0.089),
	], Color("#79644e"), 8)
	_rings(faces, Vector2.ZERO, [
		Vector3(0.052, 0.105, 0.105), Vector3(0.072, 0.108, 0.108)
	], Color("#525659"), 8)
	_rings(faces, Vector2.ZERO, [
		Vector3(0.193, 0.108, 0.108), Vector3(0.213, 0.105, 0.105)
	], Color("#656664"), 8)
	return faces


func _warden() -> Array[Dictionary]:
	var faces: Array[Dictionary] = []
	var cloth := Color("#69615c")
	var boots := Color("#3c3c44")
	var sleeve := Color("#626269")
	var face := Color("#a5806a")
	var trim := Color("#55515a")
	_rings(faces, Vector2.ZERO, [
		Vector3(0.158, 0.103, 0.073), Vector3(0.264, 0.094, 0.066),
		Vector3(0.327, 0.094, 0.068), Vector3(0.400, 0.113, 0.066),
		Vector3(0.433, 0.061, 0.043),
	], cloth, 8, PI / 8)
	_rings(faces, Vector2.ZERO, [
		Vector3(0.327, 0.095, 0.069), Vector3(0.342, 0.098, 0.070)
	], trim, 8, PI / 8)
	_rings(faces, Vector2(0, -0.008), [
		Vector3(0.422, 0.069, 0.026), Vector3(0.451, 0.051, 0.047),
		Vector3(0.507, 0.052, 0.052), Vector3(0.546, 0.042, 0.035),
		Vector3(0.566, 0.017, 0.017),
	], sleeve, 8, PI / 8)
	_rings(faces, Vector2(0, -0.047), [
		Vector3(0.453, 0.022, 0.020), Vector3(0.482, 0.032, 0.024),
		Vector3(0.516, 0.029, 0.017)
	], trim.darkened(0.4), 6)
	_rings(faces, Vector2(0, -0.060), [
		Vector3(0.461, 0.016, 0.008), Vector3(0.481, 0.022, 0.013),
		Vector3(0.501, 0.019, 0.008)
	], face, 6)
	_square(faces, Vector2(0, -0.071), 0.484, 0.492, 0.026, 0.009, trim.darkened(0.36))
	_face(faces, PackedVector3Array([Vector3(0.021, 0.411, -0.062),
		Vector3(0.047, 0.401, -0.061), Vector3(0.003, 0.346, -0.070),
		Vector3(-0.009, 0.354, -0.070)]), Color("#7e7267"))
	_square(faces, Vector2(-0.039, -0.066), 0.256, 0.283, 0.031, 0.026, Color("#433b42"))
	_square(faces, Vector2(0.022, -0.067), 0.319, 0.342, 0.028, 0.01, Color("#a58c5d"))
	for side in [-1, 1]:
		var leg := "left_leg" if side < 0 else "right_leg"
		var arm := "left_arm" if side < 0 else "right_arm"
		var hip := Vector3(side * 0.049, 0.234, 0.0)
		var shoulder := Vector3(side * 0.092, 0.401, 0.0)
		_rings(faces, Vector2(side * 0.051, -0.019), [
			Vector3(0.004, 0.034, 0.053), Vector3(0.040, 0.035, 0.057),
			Vector3(0.092, 0.026, 0.029)
		], boots, 6, PI / 6, false, leg, hip)
		_rings(faces, Vector2(side * 0.050, 0.003), [
			Vector3(0.061, 0.027, 0.028), Vector3(0.15, 0.032, 0.036),
			Vector3(0.240, 0.038, 0.037)
		], Color("#59574f"), 6, PI / 6, false, leg, hip)
		_rings(faces, Vector2(side * 0.106, -0.002), [
			Vector3(0.218, 0.019, 0.018), Vector3(0.254, 0.025, 0.024),
			Vector3(0.323, 0.030, 0.031), Vector3(0.397, 0.038, 0.034),
			Vector3(0.413, 0.027, 0.027)
		], sleeve, 6, PI / 6, false, arm, shoulder)
		_rings(faces, Vector2(side * 0.107, -0.006), [
			Vector3(0.192, 0.012, 0.013), Vector3(0.217, 0.018, 0.017),
			Vector3(0.238, 0.015, 0.014)
		], face.darkened(0.16), 6, 0.0, false, arm, shoulder)
	return faces


# A tapered rod between arbitrary endpoints. All vertices are expressed in
# character space until the rig collects faces sharing a joint.
func _rod(faces: Array[Dictionary], a: Vector3, b: Vector3, r1: float, r2: float,
		color: Color, joint := "", pivot := Vector3.ZERO) -> void:
	var start := faces.size()
	var axis := b - a
	var rotation := Quaternion(Vector3.UP, axis.normalized())
	_rings(faces, Vector2.ZERO, [Vector3(0, r1, r1), Vector3(axis.length(), r2, r2)],
		color, 6, PI/6, false, joint, pivot)
	for i in range(start, faces.size()):
		var points: PackedVector3Array = faces[i].points
		for j in points.size():
			points[j] = a + rotation * points[j]
		faces[i].points = points


# A solid plate with a convex outline in the XY plane. Coordinates go
# clockwise as seen from +Z so the outward normal of the nearer face is -Z.
func _plate(faces: Array[Dictionary], path: Array[Vector2], z: float, thickness: float,
		color: Color, joint := "", pivot := Vector3.ZERO) -> void:
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for p in path:
		front.append(Vector3(p.x, p.y, z))
		back.append(Vector3(p.x, p.y, z + thickness))
	_face(faces, front, color, false, joint, pivot)
	for i in front.size():
		var n := (i + 1) % front.size()
		_face(faces, [front[i], back[i], back[n], front[n]], color.darkened(0.17), false, joint, pivot)
	back.reverse()
	_face(faces, back, color.darkened(0.25), false, joint, pivot)


func _armored_legs(faces: Array[Dictionary], side: float, color: Color) -> void:
	var joint := "left_leg" if side < 0 else "right_leg"
	var pivot := Vector3(side * 0.052, 0.249, 0.0)
	_rings(faces, Vector2(pivot.x, -0.019), [
		Vector3(0.004, 0.036, 0.059), Vector3(0.036, 0.038, 0.056),
		Vector3(0.063, 0.029, 0.032),
	], Color("#3b3432"), 6, PI/6, false, joint, pivot)
	_rings(faces, Vector2(pivot.x, 0), [
		Vector3(0.04, 0.028, 0.031), Vector3(0.14, 0.034, 0.038),
		Vector3(0.155, 0.04, 0.042), Vector3(0.255, 0.04, 0.041),
	], color, 6, PI/6, false, joint, pivot)


func _bridge_guard() -> Array[Dictionary]:
	var faces: Array[Dictionary] = []
	var steel := Color("#979d9e")
	var chain := Color("#505761")
	var brass := Color("#c1995e")
	var red := Color("#85463d")
	# Flared mail skirt, ridged breastplate and visor slit beneath a sallet.
	_rings(faces, Vector2.ZERO, [
		Vector3(0.177, 0.115, 0.082), Vector3(0.31, 0.09, 0.063),
		Vector3(0.457, 0.11, 0.068), Vector3(0.509, 0.059, 0.051),
	], chain, 8, PI/8)
	_rings(faces, Vector2(0,-0.011), [
		Vector3(0.294, 0.104, 0.078), Vector3(0.345, 0.093, 0.067),
		Vector3(0.426, 0.118, 0.087), Vector3(0.47, 0.079, 0.058),
	], steel.darkened(0.19), 8)
	_rings(faces, Vector2(0,-0.011), [
		Vector3(0.315, 0.106, 0.084), Vector3(0.34, 0.103, 0.079),
	], Color("#4a352b"), 8)
	_plate(faces, [Vector2(-0.043,0.32),Vector2(0.043,0.32),Vector2(0.037,0.17),Vector2(0,0.146),Vector2(-0.039,0.17)],
		-0.096, 0.012, red)
	_square(faces, Vector2(0,-0.101),0.311,0.345,0.043,0.014,brass)
	_rings(faces, Vector2(0,-0.009), [
		Vector3(0.461,0.056,0.054),Vector3(0.501,0.058,0.069),
		Vector3(0.54,0.06,0.064),Vector3(0.585,0.048,0.048),Vector3(0.604,0.015,0.016),
	], steel, 8)
	_rings(faces, Vector2(0,-0.008), [
		Vector3(0.538,0.079,0.082),Vector3(0.548,0.061,0.072),
	], chain, 8)
	_square(faces, Vector2(0,-0.076),0.516,0.535,0.083,0.019,Color("#121519"))
	_square(faces, Vector2(0,-0.088),0.49,0.539,0.012,0.013,brass)
	for side in [-1.0, 1.0]:
		_armored_legs(faces, side, chain)
		var joint := "left_arm" if side < 0 else "right_arm"
		var shoulder := Vector3(side * 0.11,0.43,0)
		var elbow := Vector3(side * 0.14,0.31,0)
		var fist := Vector3(side * 0.145,0.32,-0.103)
		_rod(faces, shoulder, elbow, 0.04, 0.033, chain, joint, shoulder)
		_rod(faces, elbow, fist, 0.035, 0.025, steel, joint, shoulder)
		_rings(faces, Vector2(shoulder.x,0),[
			Vector3(0.389,0.064,0.06),Vector3(0.439,0.051,0.06),Vector3(0.465,0.027,0.04),
		], steel, 7, 0.0, false, joint, shoulder)
		_rings(faces, Vector2(fist.x,fist.z),[
			Vector3(0.292,0.022,0.024),Vector3(0.345,0.028,0.027),
		], Color("#493936"), 6, 0.0, false, joint, shoulder)
		if side < 0:
			# The shaft and hooked axe pivot in the closed gauntlet.
			_rod(faces, Vector3(fist.x,0.084,fist.z), Vector3(fist.x,0.674,fist.z),
				0.011, 0.009, Color("#846445"), "halberd", fist)
			for height in [0.162, 0.575, 0.655]:
				_rings(faces, Vector2(fist.x,fist.z),[
					Vector3(height,0.016,0.016),Vector3(height+0.022,0.016,0.016),
				], brass, 6, 0.0, false, "halberd", fist)
			_rings(faces, Vector2(fist.x,fist.z),[
				Vector3(0.672,0.012,0.012),Vector3(0.712,0.028,0.013),Vector3(0.804,0.002,0.002),
			], steel.lightened(0.22), 4, 0.0, false, "halberd", fist)
			_plate(faces, [Vector2(-0.222,0.68),Vector2(-0.14,0.65),Vector2(-0.14,0.614),
				Vector2(-0.226,0.563),Vector2(-0.238,0.61)], -0.109,0.013,steel,"halberd",fist)
			_plate(faces, [Vector2(-0.15,0.655),Vector2(-0.091,0.594),Vector2(-0.15,0.62)],
				-0.108,0.011,chain,"halberd",fist)
		else:
			# Tapered heater shield with a contrasting forked river device.
			_plate(faces, [Vector2(0.016,0.453),Vector2(0.222,0.453),Vector2(0.207,0.297),
				Vector2(0.12,0.187),Vector2(0.033,0.297)], -0.151,0.027,brass,joint,shoulder)
			_plate(faces, [Vector2(0.03,0.44),Vector2(0.207,0.44),Vector2(0.194,0.304),
				Vector2(0.12,0.206),Vector2(0.045,0.304)], -0.155,0.006,red,joint,shoulder)
			for x in [0.065,0.175]:
				_rod(faces, Vector3(0.12,0.347,-0.16),Vector3(x,0.422,-0.16),0.014,0.006,brass,joint,shoulder)
			_rod(faces, Vector3(0.12,0.25,-0.16),Vector3(0.12,0.35,-0.16),0.006,0.014,brass,joint,shoulder)
	return faces


func _broken_bell(faces: Array[Dictionary], hook: Vector3, radius: float, joint: String) -> void:
	var crown := Color("#bb8f54")
	var bronze := Color("#89633b")
	var y := hook.y
	var r := radius
	var center := Vector2(hook.x, hook.z)
	var start := faces.size()
	_rings(faces, center, [
		Vector3(y-1.54*r,r,r),Vector3(y-1.38*r,r,r),Vector3(y-1.04*r,0.72*r,0.72*r),
		Vector3(y-0.48*r,0.58*r,0.58*r),Vector3(y-0.32*r,0.24*r,0.24*r),
	], bronze, 8, PI/8, false, joint, hook)
	# The lower edge has a missing shard. Displace all shared rim corners equally.
	for i in range(start, faces.size()):
		var points: PackedVector3Array = faces[i].points
		for j in points.size():
			var p := points[j]
			if p.y < y-1.3*r and p.x > hook.x and p.z < hook.z:
				points[j] = p + Vector3.UP * r * 0.39
		faces[i].points = points
	_rod(faces, hook, hook-Vector3.UP*0.45*r, 0.21*r, 0.18*r, crown, joint, hook)
	_rod(faces, hook-Vector3.UP*1.46*r, hook-Vector3.UP*1.86*r, 0.11*r, 0.24*r, crown, joint, hook)


func _bell_keeper() -> Array[Dictionary]:
	var faces: Array[Dictionary] = []
	var robe := Color("#484352")
	var velvet := Color("#643843")
	var gold := Color("#ba935b")
	var bone := Color("#ae9c7e")
	_rings(faces, Vector2.ZERO, [
		Vector3(0.03,0.139,0.109),Vector3(0.17,0.117,0.09),Vector3(0.34,0.085,0.073),
		Vector3(0.481,0.14,0.08),Vector3(0.54,0.077,0.065),
	], robe, 10)
	_rings(faces, Vector2.ZERO, [
		Vector3(0.394,0.155,0.102),Vector3(0.477,0.176,0.103),Vector3(0.542,0.085,0.075),
	], velvet, 9)
	_rings(faces, Vector2(0,-0.014), [
		Vector3(0.515,0.076,0.079),Vector3(0.611,0.071,0.061),Vector3(0.674,0.058,0.056),
	], Color("#282730"), 8)
	_plate(faces, [Vector2(-0.037,0.606),Vector2(0.037,0.606),Vector2(0.021,0.55),
		Vector2(0,0.526),Vector2(-0.021,0.55)], -0.098,0.039,bone)
	_square(faces, Vector2(0,-0.103),0.578,0.593,0.061,0.012,Color("#17181a"))
	_rings(faces, Vector2.ZERO, [
		Vector3(0.61,0.083,0.081),Vector3(0.644,0.098,0.092),
	], gold, 8)
	# An open iron crown carries unequal, articulated bells.
	_rod(faces, Vector3(0,0.624,0),Vector3(0,0.804,0),0.018,0.009,gold)
	_rod(faces, Vector3(0,0.804,0),Vector3(0,0.804,-0.055),0.009,0.009,gold)
	_broken_bell(faces, Vector3(0,0.804,-0.055),0.053,"bell_center")
	for side in [-1.0, 1.0]:
		_armored_legs(faces, side, robe)
		var joint := "left_arm" if side < 0 else "right_arm"
		var shoulder := Vector3(side*0.134,0.457,0)
		var elbow := Vector3(side*0.196,0.33,0.023)
		var hand := Vector3(side*0.207,0.29,-0.103)
		_rod(faces, shoulder, elbow,0.047,0.05,robe,joint,shoulder)
		_rod(faces, elbow, hand,0.032,0.067,velvet,joint,shoulder)
		_rod(faces, hand, hand+Vector3.FORWARD*0.014,0.069,0.068,gold,joint,shoulder)
		_rod(faces, hand, hand+Vector3.FORWARD*0.068,0.026,0.011,bone,joint,shoulder)
		# Long stoles and weathered gilt embroidery.
		var x: float = side * 0.05
		_rod(faces,Vector3(x,0.48,-0.085),Vector3(x,0.102,-0.092),0.024,0.029,velvet)
		_rod(faces,Vector3(x,0.466,-0.112),Vector3(x,0.118,-0.122),0.006,0.005,gold)
		var hook := Vector3(side*0.112,0.752 if side < 0 else 0.725,0.0)
		_rod(faces,Vector3(x,0.63,0),hook,0.013,0.006,gold)
		_broken_bell(faces,hook,0.043,"bell_left" if side < 0 else "bell_right")
	# Sewn strips form a pleated cape with a torn, uneven hem.
	var cape_pivot := Vector3(0,0.49,0.065)
	for i in 9:
		var x := (i-4)*0.041
		var z := 0.15 - absf(x)*0.56
		var h: float = [0.18,0.082,0.134,0.039,0.118,0.055,0.141,0.099,0.202][i]
		var seam := Vector3(x*0.82,0.47,z*0.6)
		var hem := Vector3(x*1.19,h+0.03,z+0.04)
		_rod(faces,seam,hem,0.026,0.031,robe if i%2 else velvet,"cape",cape_pivot)
		_rod(faces,hem,Vector3(x*1.27,h-0.029,z+0.049),0.03,0.003,robe,"cape",cape_pivot)
	return faces


# Pigments tagged as self-lit still disappear into the street fog.
func _gem(faces: Array[Dictionary], point: Vector3, radii: Vector3, tint: Color,
		joint := "", pivot := Vector3.ZERO) -> void:
	var start := faces.size()
	_rings(faces, Vector2(point.x,point.z), [
		Vector3(point.y-radii.y, 0.003, 0.003),
		Vector3(point.y, radii.x, radii.z),
		Vector3(point.y+radii.y, 0.003, 0.003),
	], tint, 5, 0.0, false, joint, pivot)
	for i in range(start, faces.size()):
		faces[i]["glow"] = true


func _squad_arm(faces: Array[Dictionary], side: float, shoulder: Vector3, elbow: Vector3,
		fist: Vector3, fabric: Color, bracer: Color, width := 0.034) -> void:
	var joint := "left_arm" if side < 0 else "right_arm"
	_rod(faces, shoulder, elbow, width, width*0.84, fabric, joint, shoulder)
	_rod(faces, elbow, fist, width*0.97, width*0.69, bracer, joint, shoulder)
	_rings(faces, Vector2(fist.x,fist.z),[
		Vector3(fist.y-0.026,0.017,0.021),Vector3(fist.y+0.016,0.023,0.024),
		Vector3(fist.y+0.025,0.014,0.016),
	], Color("#583f35"), 6, 0.0, false, joint, shoulder)


# The bandit's curved falchion has a solid spine and a separate bevel.
# The quillons, blade and pommel turn together in the closed hand.
func _falchion(faces: Array[Dictionary], fist: Vector3) -> void:
	var bronze := Color("#b9844b")
	var offset := Vector2(fist.x,fist.y)
	var spine := [Vector2(-0.011,0.045),Vector2(-0.023,0.151),
		Vector2(-0.055,0.242),Vector2(-0.105,0.299)]
	var edge := [Vector2(0.013,0.045),Vector2(0.014,0.151),
		Vector2(-0.013,0.242),Vector2(-0.102,0.299)]
	_rod(faces, fist-Vector3.UP*0.038, fist+Vector3.UP*0.054, 0.014,0.011,
		Color("#563b32"), "blade", fist)
	_rod(faces, fist+Vector3(-0.046,0.042,0), fist+Vector3(0.041,0.046,0),
		0.009,0.007,bronze,"blade",fist)
	_rod(faces, fist-Vector3.UP*0.043, fist-Vector3.UP*0.033, 0.015,0.018,bronze,"blade",fist)
	for i in 3:
		var a: Vector2 = offset+spine[i]
		var b: Vector2 = offset+spine[i+1]
		var c: Vector2 = offset+edge[i+1]
		var d: Vector2 = offset+edge[i]
		_plate(faces,[a,b,c,d],fist.z-0.007,0.015,Color("#8c999f"),"blade",fist)
		_plate(faces,[a.lerp(d,0.59),b.lerp(c,0.59),c,d],fist.z-0.009,0.002,
			Color("#d6d9c9"),"blade",fist)


func _brigand() -> Array[Dictionary]:
	var faces: Array[Dictionary] = []
	var cloak := Color("#823f36")
	var suede := Color("#674c3e")
	var leather := Color("#42363a")
	var brass := Color("#bf925f")
	_rings(faces,Vector2.ZERO,[
		Vector3(0.186,0.091,0.063),Vector3(0.285,0.075,0.053),
		Vector3(0.386,0.11,0.061),Vector3(0.434,0.058,0.042),
	],suede,8,PI/8)
	_rings(faces,Vector2.ZERO,[
		Vector3(0.257,0.086,0.062),Vector3(0.29,0.081,0.059),
	],leather,8,PI/8)
	_square(faces,Vector2(-0.015,-0.061),0.262,0.287,0.035,0.015,brass)
	_square(faces,Vector2(0.065,-0.048),0.23,0.279,0.036,0.032,leather)
	_rod(faces,Vector3(-0.066,0.284,-0.041),Vector3(0.073,0.404,-0.053),
		0.015,0.012,leather)
	# The cowl folds over the shoulders and trails into a swept-back hood.
	_rings(faces,Vector2.ZERO,[
		Vector3(0.36,0.124,0.074),Vector3(0.397,0.134,0.077),Vector3(0.441,0.063,0.051),
	],cloak,8,PI/8)
	_rings(faces,Vector2(0,-0.019),[
		Vector3(0.413,0.061,0.05),Vector3(0.473,0.071,0.066),
		Vector3(0.519,0.057,0.052),Vector3(0.548,0.026,0.026),
	],cloak,8,PI/8)
	_rod(faces,Vector3(0,0.516,-0.019),Vector3(0,0.559,0.08),0.04,0.005,cloak)
	_plate(faces,[Vector2(-0.041,0.486),Vector2(0,0.512),Vector2(0.041,0.486),
		Vector2(0.031,0.439),Vector2(0,0.424),Vector2(-0.031,0.439)],
		-0.083,0.03,Color("#191920"))
	_plate(faces,[Vector2(-0.036,0.466),Vector2(0,0.474),Vector2(0.036,0.466),
		Vector2(0.029,0.431),Vector2(0,0.405),Vector2(-0.029,0.431)],
		-0.09,0.012,Color("#574644"))
	for side in [-1.0,1.0]:
		_armored_legs(faces,side,leather)
		_gem(faces,Vector3(side*0.015,0.479,-0.085),Vector3(0.009,0.0045,0.0045),Color("#df9355"))
		var shoulder := Vector3(side*0.094,0.388,0)
		var elbow := Vector3(side*0.132,0.288,0.029)
		var fist := Vector3(side*0.149,0.309 if side<0 else 0.268,-0.081)
		_squad_arm(faces,side,shoulder,elbow,fist,suede,leather)
		if side < 0:
			_falchion(faces,fist)
		# Two loose scarf ends full enough to read in side view.
		var hook := Vector3(0,0.414,0.047)
		_rod(faces,hook,Vector3(side*0.036,0.209+side*0.04,0.101),0.029,0.016,
			cloak,"scarf",hook)
	return faces


func _archer() -> Array[Dictionary]:
	var faces: Array[Dictionary] = []
	var pine := Color("#3a6256")
	var leather := Color("#7a5138")
	var boots := Color("#463639")
	var brass := Color("#d4a460")
	var cloth := Color("#49505a")
	var jade := Color("#aae3b2")
	_rings(faces,Vector2.ZERO,[
		Vector3(0.178,0.095,0.068),Vector3(0.278,0.075,0.052),
		Vector3(0.396,0.106,0.059),Vector3(0.447,0.056,0.044)
	],leather,8,PI/8)
	_rings(faces,Vector2.ZERO,[
		Vector3(0.254,0.085,0.063),Vector3(0.285,0.082,0.060)
	],boots,8,PI/8)
	_square(faces,Vector2(0,-0.059),0.257,0.281,0.031,0.016,brass)
	_square(faces,Vector2(-0.08,-0.026),0.219,0.27,0.049,0.047,boots)
	_rod(faces,Vector3(-0.063,0.277,-0.046),Vector3(0.087,0.404,-0.056),0.016,0.013,boots)
	# Lacquered quiver, brass lip and splayed goose feathers above one shoulder.
	var base := Vector3(-0.075,0.202,0.084)
	var mouth := Vector3(0.109,0.472,0.096)
	_rod(faces,base,mouth,0.031,0.049,boots)
	_rod(faces,base.lerp(mouth,0.947),mouth,0.052,0.053,brass)
	for i in 4:
		var shaft := mouth+Vector3((i-1.5)*0.017,0,(i%2)*0.021-0.01)
		var tip := shaft+Vector3(0.029+i*0.018,0.141-i*0.018,0.01)
		_rod(faces,shaft,tip,0.005,0.004,brass)
		_rod(faces,shaft.lerp(tip,0.57),tip,0.006,0.014,Color("#dcd3b2"))
	# Low forester's hood, pointed brow and double-layered mantle.
	_rings(faces,Vector2.ZERO,[
		Vector3(0.348,0.118,0.071),Vector3(0.408,0.131,0.081),Vector3(0.46,0.064,0.059)
	],pine,8,PI/8)
	_rings(faces,Vector2(0,-0.006),[
		Vector3(0.423,0.065,0.06),Vector3(0.497,0.073,0.068),
		Vector3(0.551,0.056,0.053),Vector3(0.577,0.021,0.024)
	],pine,8,PI/8)
	_plate(faces,[Vector2(-0.046,0.496),Vector2(0,0.54),Vector2(0.046,0.496),
		Vector2(0.035,0.446),Vector2(0,0.427),Vector2(-0.035,0.446)],-0.078,0.037,Color("#18191c"))
	_rings(faces,Vector2(0,-0.014),[
		Vector3(0.415,0.074,0.073),Vector3(0.446,0.079,0.077),Vector3(0.468,0.065,0.071)
	],cloth,7)
	_gem(faces,Vector3(0,0.36,-0.075),Vector3(0.012,0.02,0.009),brass)
	for side in [-1.0,1.0]:
		_armored_legs(faces,side,boots)
		_gem(faces,Vector3(side*0.018,0.491,-0.08),Vector3(0.011,0.005,0.005),jade)
		_rod(faces,Vector3(side*0.049,0.493,-0.082),Vector3(0,0.539,-0.096),0.009,0.013,pine)
		_rod(faces,Vector3(side*0.077,0.416,-0.056),Vector3(0,0.36,-0.071),0.006,0.006,brass)
		# Separate bracers keep both hands locked to the moving bow and string.
		var arm := "left_arm" if side<0 else "right_arm"
		var bracer := "left_bracer" if side<0 else "right_bracer"
		_rod(faces,Vector3.ZERO,Vector3.UP,0.037,0.03,cloth,arm)
		_rod(faces,Vector3.ZERO,Vector3.UP,0.029,0.019,leather,bracer)
		_rod(faces,Vector3.UP*0.12,Vector3.UP*0.21,0.031,0.03,brass,bracer)
		_rod(faces,Vector3.UP*0.82,Vector3.UP*0.91,0.023,0.023,brass,bracer)
		_rod(faces,Vector3.UP*0.9,Vector3.UP*1.115,0.024,0.021,boots,bracer)
	_recurve(faces,brass)
	return faces


func _recurve(faces: Array[Dictionary], brass: Color) -> void:
	# Bow origin is the grip. Positive Z runs back towards the string.
	var yew := Color("#cc8443")
	var linen := Color("#ded0ab")
	for side in [-1.0,1.0]:
		var prev := Vector3.ZERO
		for p in [Vector3(0,0.041,0),Vector3(0,0.093,-0.014),Vector3(0,0.143,0),
				Vector3(0,0.19,0.044),Vector3(0,0.226,0.09),BOW_TIP]:
			var tip: Vector3 = p*Vector3(1,side,1)
			var color := yew
			if p.y<0.05:
				color = Color("#704434")
			elif p==BOW_TIP:
				color = brass
			_rod(faces,prev,tip,0.014-prev.length()*0.024,0.014-tip.length()*0.024,color,"bow")
			prev = tip
		_rod(faces,Vector3.ZERO,Vector3.UP,0.0035,0.0035,linen,
			"top_string" if side>0 else "bottom_string")
	_rod(faces,Vector3.ZERO,Vector3.FORWARD*0.215,0.004,0.006,linen,"arrow")
	_rod(faces,Vector3.FORWARD*0.014,Vector3.FORWARD*0.056,0.013,0.005,yew,"arrow")
	_rod(faces,Vector3.FORWARD*0.204,Vector3.FORWARD*0.242,0.015,0.001,Color("#bccdd1"),"arrow")
	_gem(faces,Vector3.FORWARD*0.217,Vector3(0.011,0.011,0.014),Color("#ffb857"),"arrow")


func _sentinel() -> Array[Dictionary]:
	var faces: Array[Dictionary] = []
	var plate := Color("#888883")
	var iron := Color("#454754")
	var brass := Color("#bc8e4b")
	var ochre := Color("#885426")
	_rings(faces,Vector2.ZERO,[
		Vector3(0.171,0.117,0.087),Vector3(0.29,0.091,0.067),
		Vector3(0.419,0.122,0.073),Vector3(0.47,0.058,0.047),
	],iron,8,PI/8)
	_rings(faces,Vector2.ZERO,[
		Vector3(0.272,0.102,0.071),Vector3(0.315,0.105,0.073),
		Vector3(0.383,0.133,0.088),Vector3(0.43,0.12,0.073),
	],plate,8,PI/8)
	_rings(faces,Vector2(0,-0.018),[
		Vector3(0.414,0.06,0.056),Vector3(0.483,0.067,0.064),
		Vector3(0.537,0.067,0.066),Vector3(0.569,0.044,0.046),Vector3(0.583,0.018,0.018),
	],plate,8)
	_rings(faces,Vector2(0,-0.015),[
		Vector3(0.511,0.09,0.09),Vector3(0.525,0.069,0.068),
	],iron,8)
	_square(faces,Vector2(0,-0.081),0.482,0.501,0.111,0.017,Color("#14191c"))
	_square(faces,Vector2(0,-0.091),0.454,0.521,0.017,0.013,brass)
	for side in [-1.0,1.0]:
		_armored_legs(faces,side,iron)
		var joint := "left_arm" if side<0 else "right_arm"
		var shoulder := Vector3(side*0.113,0.405,0)
		var elbow := Vector3(side*0.156,0.281,0)
		var hand := Vector3(-0.204 if side<0 else 0.161,0.327,-0.126)
		_squad_arm(faces,side,shoulder,elbow,hand,iron,plate,0.044)
		_rings(faces,Vector2(shoulder.x,0),[
			Vector3(0.367,0.074,0.069),Vector3(0.422,0.068,0.065),Vector3(0.452,0.026,0.032),
		],plate,7,0.0,false,joint,shoulder)
		if side<0:
			# A short flanged mace. The grip is the center of its swing.
			var crown := hand+Vector3.UP*0.176
			_rod(faces,hand-Vector3.UP*0.058,crown,0.013,0.009,brass,"mace",hand)
			_rod(faces,crown-Vector3.UP*0.034,crown+Vector3.UP*0.032,0.03,0.028,iron,"mace",hand)
			for i in 6:
				var out := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/6)
				_rod(faces,crown+out*0.023,crown+out*0.057,0.023,0.002,plate,"mace",hand)
		else:
			# Broad brass-bound pavise with a central iron boss and sunburst.
			var stud := Vector3(0.081,0.283,-0.209)
			_plate(faces,[Vector2(-0.083,0.437),Vector2(0.079,0.478),Vector2(0.247,0.437),
				Vector2(0.226,0.132),Vector2(0.093,0.089),Vector2(-0.059,0.132)],
				-0.193,0.031,brass,joint,shoulder)
			_plate(faces,[Vector2(-0.067,0.422),Vector2(0.08,0.461),Vector2(0.23,0.421),
				Vector2(0.211,0.143),Vector2(0.093,0.106),Vector2(-0.043,0.143)],
				-0.2,0.011,ochre,joint,shoulder)
			for i in 8:
				var ray := Vector3.UP.rotated(Vector3.BACK,TAU*i/8)
				_rod(faces,stud+ray*0.045,stud+ray*(0.129 if i%2==0 else 0.093),
					0.012,0.004,brass,joint,shoulder)
			_rod(faces,stud,stud+Vector3.FORWARD*0.032,0.06,0.03,iron,joint,shoulder)
	return faces


# Only the district's ruler is built. New faces use the existing arm and
# weapon pivots so a cast, a stagger and a normal attack all move the gear.
func elite_faces(style: int) -> Array[Dictionary]:
	var faces: Array[Dictionary] = []
	match style:
		1:
			faces = _bridge_guard()
			for i in range(faces.size()-1,-1,-1):
				if faces[i].joint=="halberd":
					faces.remove_at(i)
			_patinate(faces,Color("#387477"))
			_dredger(faces)
		2:
			faces = _archer()
			_patinate(faces,Color("#828bcc"))
			_mirror_hunter(faces)
		3:
			faces = _warden()
			_patinate(faces,Color("#56324c"))
			_briar_widow(faces)
		4:
			faces = _sentinel()
			_patinate(faces,Color("#58372e"))
			_forge_knight(faces)
		5:
			faces = _bell_keeper()
			_patinate(faces,Color("#3e3168"))
			_ash_regent(faces)
	return faces


func _patinate(faces: Array[Dictionary], tint: Color) -> void:
	for face in faces:
		var hue: Color = face.color
		face.color = hue.lerp(tint,clampf(hue.v*0.84,0.0,0.58))


func _dredger(faces: Array[Dictionary]) -> void:
	var bronze := Color("#cc9859")
	var sea := Color("#63e1d1")
	var rust := Color("#906348")
	var fist := Vector3(-0.145,0.32,-0.103)
	var head := fist+Vector3.UP*0.407
	# Broad inverted flukes and a cross stock replace the spear blade.
	_rod(faces,fist-Vector3.UP*0.248,head,0.017,0.021,rust,"halberd",fist)
	_rod(faces,fist+Vector3(-0.092,0.199,0),fist+Vector3(0.092,0.199,0),
		0.017,0.017,bronze,"halberd",fist)
	_gem(faces,head,Vector3(0.029,0.031,0.024),sea,"halberd",fist)
	for side in [-1.0,1.0]:
		var hook := head+Vector3(side*0.091,-0.039,0)
		var claw := hook+Vector3(side*0.037,-0.082,0)
		_rod(faces,head,hook,0.021,0.014,bronze,"halberd",fist)
		_rod(faces,hook,claw,0.015,0.012,bronze,"halberd",fist)
		_rod(faces,claw,claw+Vector3(-side*0.029,-0.05,0),0.034,0.001,bronze,"halberd",fist)
		_gem(faces,claw,Vector3(0.012,0.016,0.019),sea,"halberd",fist)
		# A brass diver's porthole and twin valves.
		_rod(faces,Vector3(side*0.056,0.538,0),Vector3(side*0.091,0.538,0),0.03,0.026,bronze)
		_rod(faces,Vector3(side*0.129,0.445,0.02),Vector3(side*0.183,0.549,0.04),0.031,0.004,rust)
	_rod(faces,Vector3(0,0.534,-0.061),Vector3(0,0.534,-0.109),0.062,0.055,bronze)
	_rod(faces,Vector3(0,0.534,-0.109),Vector3(0,0.534,-0.117),0.045,0.045,Color("#12262c"))
	_gem(faces,Vector3(0,0.532,-0.119),Vector3(0.032,0.031,0.009),sea)
	for j in [-1,0,1]:
		var grip := Vector3(0.021*j,0.535,-0.131)
		_rod(faces,grip-Vector3.UP*0.046,grip+Vector3.UP*0.046,0.005,0.005,rust)
	for i in 9:
		var angle := TAU*i/9
		var p := Vector3(0.12+cos(angle)*0.068,0.343+sin(angle)*0.068,-0.173)
		_gem(faces,p,Vector3(0.009,0.012,0.008),sea,"right_arm",Vector3(0.11,0.43,0))


func _mirror_hunter(faces: Array[Dictionary]) -> void:
	var silver := Color("#ccdcf0")
	var frost := Color("#8de4ff")
	var blue := Color("#556489")
	_plate(faces,[Vector2(-0.048,0.509),Vector2(0,0.556),Vector2(0.048,0.509),
		Vector2(0,0.451)],-0.101,0.016,silver)
	for side in [-1.0,1.0]:
		_rod(faces,Vector3(0.042*side,0.51,-0.106),Vector3(0.005*side,0.483,-0.108),
			0.007,0.011,blue)
		_gem(faces,Vector3(0.027*side,0.496,-0.115),Vector3(0.014,0.005,0.008),frost)
		# Back-mounted leaf mirrors open into wings as the volley charges.
		var wing := "mirror_left" if side<0 else "mirror_right"
		var pivot := Vector3(0.088*side,0.389,0.097)
		for j in 4:
			var tip := pivot+Vector3((0.136+j*0.042)*side,0.276-j*0.096,0.032)
			var center := pivot.lerp(tip,0.62)
			_rod(faces,pivot,center,0.012,0.045,blue,wing,pivot)
			_rod(faces,center,tip,0.046,0.002,silver,wing,pivot)
			_gem(faces,tip.lerp(center,0.29)+Vector3.FORWARD*0.014,Vector3(0.012,0.03,0.012),
				frost,wing,pivot)
		for y in [0.098,0.166,0.206]:
			var shaft := Vector3(0,side*y,(y-0.143)*0.74)
			var shard := shaft+Vector3(0,side*0.041,-0.064)
			_rod(faces,shaft,shard,0.017,0.002,silver,"bow")
			_gem(faces,shard,Vector3(0.009,0.013,0.01),frost,"bow")


func _briar_widow(faces: Array[Dictionary]) -> void:
	var bark := Color("#8e6356")
	var berry := Color("#ff6374")
	var vine := Color("#627542")
	var lace := Color("#38243a")
	# A black, pleated train leaves the front hem open for the feet.
	for j in 13:
		var angle := (j-6)*0.41
		var start := Vector3(0.077*sin(angle),0.324,0.056*cos(angle))
		var hem := Vector3(0.161*sin(angle),0.052+0.042*(j%2),0.171*cos(angle)+0.047)
		_rod(faces,start,hem,0.022,0.043,lace if j%2 else Color("#6e2c47"))
		_rod(faces,hem,hem+Vector3(0,-0.042,0.013),0.041,0.001,lace)
	_plate(faces,[Vector2(-0.046,0.512),Vector2(0,0.55),Vector2(0.046,0.512),
		Vector2(0,0.431)],-0.082,0.03,Color("#1c1c27"))
	for side in [-1.0,1.0]:
		_gem(faces,Vector3(0.018*side,0.491,-0.086),Vector3(0.012,0.007,0.005),berry)
		var joint := "left_arm" if side<0 else "right_arm"
		var pivot := Vector3(side*0.092,0.401,0)
		var base := Vector3(side*0.037,0.529,0)
		for step in 5:
			var tip := base+Vector3(side*(0.024+0.027*(step%2)),0.051-0.009*step,0.006)
			_rod(faces,base,tip,0.021-step*0.003,0.017-step*0.003,bark)
			_rod(faces,base,base+Vector3(-side*0.013,0.089,-0.023),0.015,0.001,vine)
			if step%2==1:
				_gem(faces,tip+Vector3.FORWARD*0.012,Vector3(0.017,0.024,0.015),berry)
			base = tip
		# Paired serrated shoots grow from each sleeve.
		for j in 4:
			var thorn := Vector3(side*0.118,0.421-j*0.052,0.008)
			_rod(faces,thorn,thorn+Vector3(side*(0.111-j*0.012),0.118-j*0.028,0.022),
				0.029,0.001,vine,joint,pivot)
			_gem(faces,thorn+Vector3(0,0,-0.033),Vector3(0.017,0.02,0.014),berry,joint,pivot)
		for j in 3:
			var finger := Vector3(side*(0.093+j*0.017),0.217,-0.004)
			var nail := finger+Vector3(side*(j-1)*0.023,-0.129,-0.019)
			_rod(faces,finger,nail,0.014,0.001,bark,joint,pivot)


func _forge_knight(faces: Array[Dictionary]) -> void:
	var iron := Color("#48424c")
	var bronze := Color("#c58b4d")
	var heat := Color("#ff7029")
	var joint := "right_arm"
	var pivot := Vector3(0.113,0.405,0)
	var door := Vector3(0.081,0.283,-0.248)
	_rod(faces,door,door+Vector3.FORWARD*0.041,0.142,0.123,bronze,joint,pivot)
	_rod(faces,door+Vector3.FORWARD*0.04,door+Vector3.FORWARD*0.049,0.106,0.106,iron,joint,pivot)
	# Furnace bars and coals burn behind the visor as well as the shield.
	for i in range(-2,3):
		var slit := door+Vector3(i*0.032,0,-0.056)
		_gem(faces,slit,Vector3(0.013,0.097-absf(i)*0.015,0.01),heat,joint,pivot)
	_gem(faces,Vector3(0,0.492,-0.101),Vector3(0.062,0.011,0.008),heat)
	var hand := Vector3(-0.204,0.327,-0.126)
	var hammer := hand+Vector3.UP*0.176
	for side in [-1.0,1.0]:
		var end := hammer+Vector3(side*0.107,0,0)
		_rod(faces,hammer,end,0.065,0.087,iron,"mace",hand)
		_rod(faces,hammer.lerp(end,0.76),end,0.09,0.089,bronze,"mace",hand)
		_gem(faces,end+Vector3(side*0.004,0,0),Vector3(0.023,0.055,0.064),heat,"mace",hand)
		var vent := Vector3(side*0.149,0.452,0.112)
		var cap := vent+Vector3(side*0.062,0.241,0.025)
		_rod(faces,vent-Vector3.UP*0.16,cap,0.056,0.039,iron)
		for t in [0.12,0.62,0.94]:
			var ring := vent.lerp(cap,t)
			_rod(faces,ring,ring+Vector3.UP*0.019,0.052,0.05,bronze)
		_gem(faces,cap+Vector3.UP*0.023,Vector3(0.028,0.075,0.029),heat)


func _ash_regent(faces: Array[Dictionary]) -> void:
	var gold := Color("#efbc63")
	var void_tint := Color("#ae88ef")
	var dark := Color("#392344")
	var heart := Vector3(0,0.488,-0.111)
	_gem(faces,heart,Vector3(0.039,0.063,0.021),void_tint)
	# Broken solar wheel. A separate axle lets the spokes revolve behind the
	# mantle without disturbing the hanging bells of the original robe.
	var pivot := Vector3(0,0.532,0.193)
	for i in 20:
		var angle := TAU*i/20.0
		var ray := Vector3(sin(angle),cos(angle),0)
		var next := Vector3(sin(angle+TAU/20),cos(angle+TAU/20),0)
		if i%5!=0:
			_rod(faces,pivot+ray*0.324,pivot+next*0.324,0.012,0.012,gold,"wheel",pivot)
		var tip := pivot+ray*(0.45 if i%5==0 else 0.361)
		_rod(faces,pivot+ray*0.267,tip,0.022,0.002,dark,"wheel",pivot)
		_gem(faces,pivot+ray*0.323,Vector3(0.017,0.017,0.017),void_tint,"wheel",pivot)
	for side in [-1.0,1.0]:
		var arm := "left_arm" if side<0 else "right_arm"
		var shoulder := Vector3(side*0.134,0.457,0)
		var hand := Vector3(side*0.207,0.29,-0.103)
		for j in 3:
			var tip := hand+Vector3(side*(0.015+j*0.046),0.066-j*0.071,-0.165)
			_rod(faces,hand,tip,0.025,0.002,gold,arm,shoulder)
			_gem(faces,tip,Vector3(0.016,0.024,0.013),void_tint,arm,shoulder)
		_gem(faces,Vector3(side*0.015,0.585,-0.112),Vector3(0.011,0.008,0.011),void_tint)
		_rod(faces,Vector3(side*0.049,0.621,-0.071),Vector3(side*0.158,0.787,-0.083),
			0.024,0.001,gold)


# District creatures share one articulated mesh template per species.
func creature_faces(species: int) -> Array[Dictionary]:
	var faces: Array[Dictionary] = []
	match species:
		1: _crab(faces)
		2: _prism(faces)
		3: _hound(faces)
		4: _kiln(faces)
		5: _gargoyle(faces)
	return faces


func _crab(f: Array[Dictionary]) -> void:
	var patina := Color("#467975")
	var dark := Color("#273747")
	var copper := Color("#cb754d")
	var salt := Color("#ddd3ae")
	var jade := Color("#65ebc9")
	_rings(f,Vector2.ZERO,[Vector3(0.086,0.09,0.081),Vector3(0.14,0.161,0.138),
		Vector3(0.208,0.187,0.154),Vector3(0.234,0.145,0.12)],dark,10)
	_rings(f,Vector2.ZERO,[Vector3(0.201,0.196,0.158),Vector3(0.231,0.204,0.166),
		Vector3(0.30,0.11,0.089),Vector3(0.32,0.063,0.045)],patina,10)
	for i in 5:
		var p := Vector3(0.073*sin(2.4*i),0.287,0.078*cos(2.4*i))
		_rod(f,p,p+Vector3(0.014,0.047+0.022*(i%2),0.017),0.031,0.012,salt)
	for s in [-1,1]:
		var eye := Vector3(s*0.064,0.291,-0.138)
		_rod(f,eye+Vector3(0,-0.068,0.011),eye,0.023,0.016,dark)
		_gem(f,eye,Vector3(0.028,0.023,0.021),jade)
		for i in 3:
			var z := i*0.092-0.066
			var hip := Vector3(s*0.115,0.141,z)
			var knee := Vector3(s*(0.243+0.025*(i%2)),0.189,z*1.5)
			var joint := "legs_a" if (i%2==0)==(s<0) else "legs_b"
			var pivot := Vector3(0,0.144,0)
			_rod(f,hip,knee,0.031,0.022,copper,joint,pivot)
			_rod(f,knee,knee+Vector3(s*0.053,-0.186,z*0.37),0.031,0.007,patina,joint,pivot)
		var arm := "left" if s<0 else "right"
		var elbow := Vector3(0.119*s,0.182,-0.073)
		var wrist := Vector3(0.242*s,0.186,-0.209)
		var hand := Vector3(s*0.189,0.194,-0.299)
		_rod(f,elbow,wrist,0.039,0.052,patina,arm,elbow)
		_rod(f,wrist,hand,0.063,0.083,copper,arm,elbow)
		for side in [-1,1]:
			var knuckle := hand+Vector3(side*s*0.061,0.029,-0.056)
			var tip := hand+Vector3(0,0.096,-0.132)
			_rod(f,hand,knuckle,0.051,0.032,copper,arm,elbow)
			_rod(f,knuckle,tip+Vector3(side*s*0.021,0,0),0.034,0.003,salt,arm,elbow)
			_gem(f,knuckle+Vector3(side*s*0.008,0.014,-0.014),Vector3(0.014,0.015,0.009),jade,arm,elbow)


func _prism(f: Array[Dictionary]) -> void:
	var ice := Color("#9ad9ff")
	var dark := Color("#21294a")
	var sky := Color("#6b82be")
	var silver := Color("#c3c2ce")
	var core := Vector3(0,0.466,0)
	_rod(f,core+Vector3.BACK*0.064,core,0.073,0.118,sky)
	_rod(f,core,core+Vector3.FORWARD*0.063,0.118,0.09,dark)
	_gem(f,core+Vector3.FORWARD*0.074,Vector3(0.062,0.073,0.031),ice,"eye",core)
	_rod(f,core+Vector3.FORWARD*0.089,core+Vector3.FORWARD*0.114,0.027,0.014,dark,"eye",core)
	for i in 8:
		var dir := Vector3.UP.rotated(Vector3.BACK,TAU*i/8)
		var mid := core+dir*0.193
		var tip := core+dir*(0.308 if i%2==0 else 0.237)
		_rod(f,core+dir*0.133,mid,0.004,0.053,sky,"ring",core)
		_rod(f,mid,tip,0.053,0.002,silver,"ring",core)
		_gem(f,mid+Vector3.FORWARD*0.052,Vector3(0.015,0.015,0.012),ice,"ring",core)
	for s in [-1,1]:
		var side := "left" if s<0 else "right"
		var p := core+Vector3(0.253*s,-0.032,-0.121)
		for j in [-1,1]:
			_rod(f,p,p+Vector3(s*0.054,j*0.118,0.042),0.031,0.002,sky,side,p)
		_gem(f,p,Vector3(0.032,0.077,0.052),ice,side,p)


func _hound(f: Array[Dictionary]) -> void:
	var bark := Color("#614047")
	var coal := Color("#312432")
	var fur := Color("#ae7962")
	var red := Color("#ff5264")
	var wood := Color("#b69665")
	# Tapered ribcage, raised hackles and a bundle of living roots for a tail.
	_rod(f,Vector3(0,0.278,-0.137),Vector3(0,0.24,0.05),0.102,0.065,bark)
	_rod(f,Vector3(0,0.24,0.05),Vector3(0,0.255,0.202),0.065,0.084,fur)
	var rump := Vector3(0,0.25,0.192)
	_rod(f,rump,rump+Vector3(0,0.126,0.129),0.042,0.023,bark,"tail",rump)
	_rod(f,rump+Vector3(0,0.126,0.129),rump+Vector3(0,0.093,0.235),0.023,0.003,wood,"tail",rump)
	var neck := Vector3(0,0.305,-0.138)
	var brow := Vector3(0,0.338,-0.237)
	_rod(f,neck,brow,0.124,0.095,fur,"jaw",neck)
	_rod(f,brow,brow+Vector3(0,-0.044,-0.123),0.079,0.036,coal,"jaw",neck)
	for s in [-1,1]:
		var muzzle := brow+Vector3(s*0.024,-0.044,-0.101)
		_rod(f,brow+Vector3(s*0.068,0.044,-0.03),muzzle,0.022,0.012,fur,"jaw",neck)
		_rod(f,brow+Vector3(s*0.049,0.023,0.01),brow+Vector3(s*0.079,0.102,0.049),0.039,0.003,coal,"jaw",neck)
		_rod(f,muzzle,muzzle+Vector3(0,-0.015,-0.02),0.011,0.006,Color("#cabac1"),"jaw",neck)
		_gem(f,brow+Vector3(s*0.049,0.01,-0.086),Vector3(0.031,0.018,0.022),red,"jaw",neck)
		_rod(f,brow+Vector3(s*0.034,-0.041,-0.094),brow+Vector3(s*0.038,-0.099,-0.114),0.014,0.003,Color("#dec3ac"),"jaw",neck)
		var fork := brow+Vector3(0.122*s,0.11,0.049)
		_rod(f,brow+Vector3(s*0.05,0,0),fork,0.028,0.017,bark,"jaw",neck)
		for i in [-1,1]:
			_rod(f,fork,fork+Vector3(s*i*0.057,0.076,0.035*i),0.018,0.003,wood,"jaw",neck)
		for i in 5:
			var p := Vector3(s*0.043,0.333-i*0.011,-0.129+i*0.072)
			_rod(f,p,p+Vector3(0.03*s,0.119-i*0.014,0.085),0.036,0.003,wood)
			if i%2==0:
				_gem(f,p+Vector3(0.029*s,0.045,0.013),Vector3(0.018,0.032,0.017),red)
		for k in [-1,1]:
			var hip := Vector3(s*0.068,0.253,0.017+k*0.147)
			var joint := ("front" if k<0 else "back")+("L" if s<0 else "R")
			var elbow := hip+Vector3(0,-0.11,-k*0.044)
			var ankle := hip+Vector3(0,-0.222,0.019)
			_rod(f,hip,elbow,0.051,0.027,bark,joint,hip)
			_rod(f,elbow,ankle,0.027,0.018,fur,joint,hip)
			_rod(f,ankle,ankle+Vector3(0,-0.013,-0.064),0.026,0.016,coal,joint,hip)


func _kiln(f: Array[Dictionary]) -> void:
	var rust := Color("#a36339")
	var iron := Color("#37303a")
	var steel := Color("#66505a")
	var orange := Color("#ff752b")
	var gold := Color("#ffce68")
	_rings(f,Vector2.ZERO,[Vector3(0.094,0.139,0.184),Vector3(0.164,0.202,0.249),
		Vector3(0.187,0.215,0.259)],iron,10)
	_rings(f,Vector2.ZERO,[Vector3(0.182,0.224,0.27),Vector3(0.222,0.219,0.263)],rust,10)
	_rings(f,Vector2.ZERO,[Vector3(0.216,0.202,0.251),Vector3(0.324,0.167,0.193),
		Vector3(0.421,0.083,0.088)],steel,10)
	for i in 10:
		var theta := TAU*i/10
		var edge := Vector3(sin(theta)*0.212,0.209,cos(theta)*0.253)
		var rim := Vector3(sin(theta)*0.172,0.324,cos(theta)*0.194)
		_rod(f,edge,rim,0.023,0.021,iron)
		_rod(f,rim,Vector3(0,0.446,0),0.021,0.018,iron)
		_gem(f,rim+Vector3(sin(theta)*0.021,0,cos(theta)*0.021),Vector3(0.016,0.021,0.015),orange)
	var neck := Vector3(0,0.225,-0.168)
	var maw := Vector3(0,0.212,-0.322)
	_rod(f,neck,maw,0.068,0.101,iron,"head",neck)
	_rod(f,maw,maw+Vector3.FORWARD*0.026,0.109,0.092,rust,"head",neck)
	_gem(f,maw+Vector3.FORWARD*0.027,Vector3(0.068,0.071,0.032),orange,"head",neck)
	for i in [-1,0,1]:
		var p := maw+Vector3(0.034*i,0,-0.055)
		_rod(f,p+Vector3.UP*0.079,p+Vector3.DOWN*0.079,0.009,0.009,iron,"head",neck)
	for s in [-1,1]:
		var eye := maw+Vector3(0.065*s,0.086,-0.006)
		_rod(f,eye+Vector3(0,-0.061,0.092),eye,0.066,0.036,steel,"head",neck)
		_gem(f,eye+Vector3.FORWARD*0.027,Vector3(0.029,0.016,0.018),gold,"head",neck)
		var pipe := Vector3(0.076*s,0.332,0.095)
		var top := pipe+Vector3(s*0.043,0.162,0.028)
		_rod(f,pipe,top,0.056,0.041,iron)
		_rod(f,top-Vector3.UP*0.021,top,0.054,0.052,rust)
		_gem(f,top,Vector3(0.035,0.034,0.032),orange)
		for k in [-1,1]:
			var joint := ("front" if k<0 else "back")+("L" if s<0 else "R")
			var hip := Vector3(s*0.134,0.178,k*0.116)
			var foot := hip+Vector3(s*0.058,-0.146,k*0.024)
			_rod(f,hip,foot,0.063,0.053,steel,joint,hip)
			_rod(f,foot+Vector3.UP*0.041,foot,0.066,0.07,rust,joint,hip)
			for i in [-1,0,1]:
				var toe := foot+Vector3(0.034*i,0,-0.028)
				_rod(f,toe,toe+Vector3(0,-0.029,-0.067),0.022,0.004,iron,joint,hip)


func _gargoyle(f: Array[Dictionary]) -> void:
	var obsidian := Color("#30303f")
	var stone := Color("#69657b")
	var leather := Color("#512f54")
	var gold := Color("#d3a35d")
	var light := Color("#e197f9")
	_rings(f,Vector2.ZERO,[Vector3(0.168,0.049,0.055),Vector3(0.286,0.072,0.077),
		Vector3(0.372,0.125,0.089),Vector3(0.411,0.088,0.074)],obsidian,7)
	_rod(f,Vector3(0,0.403,-0.059),Vector3(0,0.466,-0.122),0.087,0.071,stone)
	_rod(f,Vector3(0,0.453,-0.111),Vector3(0,0.418,-0.211),0.062,0.006,gold)
	_gem(f,Vector3(0,0.334,-0.087),Vector3(0.029,0.043,0.017),light)
	for s in [-1,1]:
		var horn := Vector3(s*0.051,0.476,-0.103)
		_rod(f,horn,horn+Vector3(s*0.079,0.125,0.087),0.037,0.003,gold)
		_gem(f,Vector3(s*0.031,0.463,-0.152),Vector3(0.024,0.011,0.014),light)
		for i in 3:
			var p := Vector3(s*0.014,0.308+i*0.026,-0.078)
			_rod(f,p,Vector3(s*(0.082+i*0.02),p.y+0.046,-0.044),0.008,0.017,stone)
		var limb := "left" if s<0 else "right"
		var shoulder := Vector3(0.094*s,0.369,0.014)
		var wrist := Vector3(s*0.196,0.209,-0.144)
		var elbow := Vector3(s*0.19,0.249,0.021)
		_rod(f,shoulder,elbow,0.041,0.031,stone,limb,shoulder)
		_rod(f,elbow,wrist,0.029,0.023,obsidian,limb,shoulder)
		for i in [-1,0,1]:
			var finger := wrist+Vector3(s*i*0.043,0.004,-0.075)
			_rod(f,wrist,finger,0.018,0.013,stone,limb,shoulder)
			_rod(f,finger,finger+Vector3(-s*i*0.02,-0.046,-0.039),0.013,0.002,gold,limb,shoulder)
		var hip := Vector3(s*0.047,0.223,0)
		var knee := Vector3(s*0.088,0.147,-0.072)
		var leg := limb+"_leg"
		_rod(f,hip,knee,0.055,0.043,stone,leg,hip)
		_rod(f,knee,hip+Vector3(s*0.059,-0.152,0.116),0.033,0.019,obsidian,leg,hip)
		_rod(f,hip+Vector3(s*0.059,-0.152,0.116),hip+Vector3(s*0.035,-0.216,0.024),0.02,0.004,gold,leg,hip)
		# Raked, scalloped wings. Each finger supports a thin membrane.
		var wing := limb+"_wing"
		var pivot := Vector3(s*0.073,0.37,0.06)
		var peak := Vector3(s*0.29,0.614,0.129)
		_rod(f,pivot,peak,0.037,0.019,stone,wing,pivot)
		_rod(f,peak,peak+Vector3(s*0.033,0.083,-0.041),0.023,0.002,gold,wing,pivot)
		var prior := pivot
		for j in 4:
			var ray := Vector3(s*(0.144+j*0.127),0.195+j*0.064,0.21)
			var fold := prior.lerp(ray,0.5)+Vector3(0,0.065,0.047)
			for trio in [[prior,fold,peak],[fold,ray,peak]]:
				_face(f,trio,leather,false,wing,pivot)
				trio.reverse()
				_face(f,trio,leather,false,wing,pivot)
			_rod(f,peak,ray,0.014,0.004,stone,wing,pivot)
			_rod(f,ray,ray+Vector3(0.009*s,-0.053,0.019),0.011,0.001,gold,wing,pivot)
			prior = ray


# Back ornaments unfold at the second phase. All six share a pivot behind
# the shoulders. Their tips stay clear of the weapon hand and the attack cue.
func ascended_faces(style: int) -> Array[Dictionary]:
	var f: Array[Dictionary] = []
	var glow: Color = [Color("#6cf6ba"),Color("#62e6da"),Color("#92d9ff"),
		Color("#ff5571"),Color("#ff9b38"),Color("#c788ff")][style]
	var rim: Color = [Color("#9bb69f"),Color("#7e9999"),Color("#a6bce8"),
		Color("#527449"),Color("#c84120"),Color("#ffcd70")][style]
	if style in [0,5]:
		var radius := 0.371 if style==5 else 0.282
		for i in 24:
			var ray := Vector3.UP.rotated(Vector3.BACK,TAU*i/24)
			var next := Vector3.UP.rotated(Vector3.BACK,TAU*(i+1)/24)
			_rod(f,ray*radius,next*radius,0.009,0.008,rim)
			if i%2==0:
				_rod(f,ray*(radius-0.023),ray*(radius+(0.122 if i%6==0 else 0.069)),0.027,0.002,rim)
				_gem(f,ray*radius+Vector3.FORWARD*0.021,Vector3(0.017,0.021,0.011),glow)
		return f
	for s in [-1,1]:
		match style:
			1:
				for i in 13:
					var point := Vector3((0.044+0.029*i)*s,-0.12+0.0054*(i-4)*(i-4),0)
					if i%2==0:
						for j in 6:
							var dir := Vector3.UP.rotated(Vector3.BACK,TAU*j/6)
							var other := Vector3.UP.rotated(Vector3.BACK,TAU*(j+1)/6)
							_rod(f,point+dir*0.038,point+other*0.038,0.009,0.009,rim)
					else:
						_gem(f,point,Vector3(0.014,0.037,0.022),glow)
			2:
				for i in 6:
					var p := Vector3(0.16*s,-0.095,0)
					var blade := Vector3((0.22+0.061*i)*s,0.365-0.108*i,0.014)
					_rod(f,p,p.lerp(blade,0.62),0.007,0.037,rim)
					_rod(f,p.lerp(blade,0.62),blade,0.038,0.002,rim)
					_gem(f,blade,Vector3(0.019,0.043,0.024),glow)
			3:
				var stem := Vector3(s*0.116,-0.165,0)
				for i in 6:
					var bud := Vector3(s*(0.183+0.039*i),-0.182+0.092*i,0)
					_rod(f,stem,bud,0.018,0.015,rim)
					_rod(f,bud,bud+Vector3(-0.089*s,0.033,-0.01),0.02,0.002,rim)
					if i%2:
						for j in 5:
							var petal := Vector3.UP.rotated(Vector3.BACK,TAU*j/5)*0.064
							_rod(f,bud,bud+petal,0.023,0.028,Color("#c23654"))
						_gem(f,bud+Vector3.FORWARD*0.026,Vector3(0.032,0.046,0.012),glow)
					stem = bud
			4:
				for i in 7:
					var base := Vector3(s*(0.029+i*0.027),-0.165-i*0.009,0.028)
					var tip := base+Vector3(s*(0.112+0.014*i),0.265+(i%3)*0.112,0)
					_rod(f,base,tip,0.056,0.001,rim)
					_gem(f,tip+Vector3(0,-0.086,-0.034),Vector3(0.026,0.109,0.031),glow)
	return f
