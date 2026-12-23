extends RefCounted

var forms: Dictionary


func _init() -> void:
	forms = {
		"lamp": _lamp(), "barrel": _barrel(), "warden": _warden(),
		"bridge_guard": _bridge_guard(), "bell_keeper": _bell_keeper(),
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
