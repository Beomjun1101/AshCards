extends RefCounted

var forms: Dictionary


func _init() -> void:
	forms = {"lamp": _lamp(), "barrel": _barrel(), "warden": _warden()}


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
