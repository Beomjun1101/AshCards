extends Node2D

const WIDTH := 320
const HEIGHT := 180
const EYE_HEIGHT := 0.51
const WALL_FOG := Color("#808989")
const FacadeArt = preload("res://facade_art.gd")
const CityModels = preload("res://pixel_city_models.gd")
const GROUND = preload("res://pixel_ground.gdshader")
const SETTS = preload("res://art/pixel_city/setts.png")
const SKYLINE = preload("res://art/pixel_city/skyline.png")
const FACADES := [
	preload("res://art/pixel_city/front_0.png"),
	preload("res://art/pixel_city/front_1.png"),
	preload("res://art/pixel_city/front_2.png"),
	preload("res://art/pixel_city/front_3.png"),
	preload("res://art/pixel_city/front_4.png"),
	preload("res://art/pixel_city/front_5.png"),
]
const WALL_HEIGHTS := [2.12, 2.26, 2.16, 2.08, 2.42, 2.30, 1.92, 2.55, 2.07, 3.36, 2.25, 2.12]

var focal := 137.0
var horizon := 85.33
var origin := Vector2.ZERO
var facing := Vector2.UP
var flame := 0.0
var world: Node2D
var ground: ShaderMaterial
var wall_depths := PackedFloat32Array()
var wall_data := PackedFloat32Array()
var wall_image: Image
var wall_texture: ImageTexture
var facade_texture: ImageTexture
var triangle_points := PackedVector2Array()
var triangle_colors := PackedColorArray()
var triangle_indices := PackedInt32Array()
var models := CityModels.new()


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	wall_depths.resize(WIDTH)
	wall_data.resize(WIDTH * 12)
	wall_image = Image.create_empty(WIDTH, 3, false, Image.FORMAT_RGBAF)
	wall_texture = ImageTexture.create_from_image(wall_image)
	var atlas := Image.create_empty(48 * WALL_HEIGHTS.size(), 72, false, Image.FORMAT_RGBA8)
	var painter := FacadeArt.new()
	for id in WALL_HEIGHTS.size():
		var base: Image = FACADES[id].get_image() if id < FACADES.size() else null
		var image := painter.elevation(id + 1, base)
		atlas.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(id * 48, 0))
	facade_texture = ImageTexture.create_from_image(atlas)
	ground = ShaderMaterial.new()
	ground.shader = GROUND
	ground.set_shader_parameter("setts", SETTS)
	ground.set_shader_parameter("skyline", SKYLINE)
	ground.set_shader_parameter("eye_height", EYE_HEIGHT)
	ground.set_shader_parameter("wall_heights", PackedFloat32Array(WALL_HEIGHTS))
	ground.set_shader_parameter("facade_atlas", facade_texture)
	ground.set_shader_parameter("wall_columns", wall_texture)
	var background := ColorRect.new()
	background.size = Vector2(WIDTH, HEIGHT)
	background.z_index = -1
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.material = ground
	add_child(background)


func update_view(at: Vector2, angle: float, fov: float, vertical_offset: float, light: float) -> void:
	origin = at
	facing = Vector2(sin(angle), -cos(angle))
	focal = WIDTH * 0.5 / tan(deg_to_rad(fov) * 0.5)
	horizon = 85.33 + vertical_offset
	flame = light
	ground.set_shader_parameter("origin", origin)
	ground.set_shader_parameter("facing", facing)
	ground.set_shader_parameter("focal", focal)
	ground.set_shader_parameter("horizon", horizon)
	ground.set_shader_parameter("angle", angle)
	ground.set_shader_parameter("flame", flame)
	ground.set_shader_parameter("lamp_points", world.nearest_lights(origin))
	_cast_wall_columns()
	queue_redraw()


func _cast_wall_columns() -> void:
	var right := Vector2(-facing.y, facing.x)
	for column in WIDTH:
		var ray := facing + right * (column + 0.5 - WIDTH * 0.5) / focal
		var hit: Vector4 = world.trace(origin, ray)
		var depth := maxf(hit.x, 0.015)
		var pixel := column * 4
		wall_depths[column] = depth
		wall_data[pixel] = depth
		wall_data[pixel + 1] = hit.z
		wall_data[pixel + 2] = hit.w
		wall_data[pixel + 3] = hit.y
		var upper: Vector4 = world.upper_hit
		pixel += WIDTH * 4
		wall_data[pixel] = maxf(upper.x, 0.015)
		wall_data[pixel + 1] = upper.z
		wall_data[pixel + 2] = upper.w
		wall_data[pixel + 3] = upper.y
		pixel += WIDTH * 4
		# Sign encodes wall orientation, magnitude is the exit depth.
		var eave: Vector4 = world.overhang
		wall_data[pixel] = maxf(eave.x, 0.015)
		wall_data[pixel + 1] = eave.z
		wall_data[pixel + 2] = eave.w
		wall_data[pixel + 3] = world.overhang_end * (1.0 if eave.y > 0 else -1.0)
	wall_image.set_data(WIDTH, 3, false, Image.FORMAT_RGBAF, wall_data.to_byte_array())
	wall_texture.update(wall_image)


func _fog(distance: float) -> float:
	return smoothstep(0.55, 8.0, distance)


func _draw() -> void:
	if world == null:
		return
	var right := Vector2(-facing.y, facing.x)

	var ordered: Array[Dictionary] = world.visible_sprites()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return facing.dot(a.position - origin) > facing.dot(b.position - origin))
	var volumes: Array[Dictionary] = world.visible_models()
	for prop in volumes:
		if prop.has("shadow"):
			_draw_shadow(prop, right)
	_draw_volumes(volumes, right)
	for prop in ordered:
		_draw_sprite(prop, right)


func _draw_surface_strip(image: Texture2D, column: int, top: float, bottom: float, x: float,
		tint: Color) -> void:
	draw_texture_rect_region(image, Rect2(column, top, 1, bottom - top),
		Rect2(x, 0, 1, image.get_height()), tint)


func _draw_sprite(prop: Dictionary, right: Vector2) -> void:
	var offset: Vector2 = prop.position - origin
	var depth := facing.dot(offset)
	if depth < 0.15 or depth > 22:
		return
	var image: Texture2D = prop.image
	var height: float = prop.height * focal / depth
	var width := height * image.get_width() / image.get_height()
	var center := WIDTH * 0.5 + right.dot(offset) * focal / depth
	var left := center - width * 0.5
	var ground_y: float = prop.get("elevation", 0.0)
	var bottom := ceilf(horizon + (EYE_HEIGHT - ground_y) * focal / depth)
	var top := floorf(bottom - height - prop.get("bob", 0.0))
	var illumination := clampf(0.84 - depth * 0.025 + flame * maxf(0.0, 1.0 - depth / 4.4) * 0.2, 0.49, 1.0)
	var glow: float = world.lamp_light_at(prop.position)
	var tint := Color(illumination + glow, illumination + glow * 0.75,
		illumination + glow * 0.40, maxf(0.25, 1.0 - depth / 31.0))
	if prop.get("emissive", false):
		tint = Color(1.0, 0.90, 0.79, prop.get("opacity", 1.0))
	var flip: bool = prop.get("flip", false)
	for column in range(maxi(0, floori(left)), mini(WIDTH, ceili(left + width))):
		if depth >= wall_depths[column]:
			continue
		var u := clampf((column + 0.5 - left) / width, 0.0, 0.999)
		if flip:
			u = 0.999 - u
		_draw_surface_strip(image, column, top, bottom, floorf(u * image.get_width()), tint)


func _draw_shadow(prop: Dictionary, right: Vector2) -> void:
	var offset: Vector2 = prop.position - origin
	var depth := facing.dot(offset)
	if depth < 0.18 or offset.length_squared() >= 64.0:
		return
	var center := WIDTH * 0.5 + right.dot(offset) * focal / depth
	var ground_y := horizon + EYE_HEIGHT * focal / depth
	var radius: Vector2 = prop.shadow
	var half_width := radius.x * focal / depth
	var half_height := clampf(radius.y * EYE_HEIGHT * focal / (depth * depth), 0.65, 8.5)
	for column in range(maxi(0, ceili(center - half_width)), mini(WIDTH, ceili(center + half_width))):
		if depth >= wall_depths[column]:
			continue
		var u := (column - center) / half_width
		var height := maxf(1.0, roundf(2.0 * half_height * sqrt(maxf(0.0, 1.0 - u * u))))
		draw_rect(Rect2(column, floorf(ground_y - height * 0.45), 1, height),
			Color(0.085, 0.08, 0.10, 0.60 * (1.0 - _fog(offset.length()))))


func _draw_volumes(volumes: Array[Dictionary], right: Vector2) -> void:
	var visible: Array[Dictionary] = []
	var eye := Vector3(origin.x, EYE_HEIGHT, origin.y)
	var key_light := Vector3(-0.48, 0.76, 0.43).normalized()
	for prop in volumes:
		var offset: Vector2 = prop.position - origin
		var depth := facing.dot(offset)
		if depth < 0.04 or offset.length_squared() >= 68.0 or absf(right.dot(offset)) > depth * WIDTH / (2.0 * focal) + 0.48:
			continue
		var lit: float = world.lamp_light_at(prop.position)
		lit += flame * maxf(0.0, 1.0 - offset.length() / 4.1) * 0.29
		var turn: float = prop.get("yaw", 0.0)
		var stride: float = prop.get("stride", 0.0)
		var lean: float = prop.get("lean", 0.0)
		var frames := models.faces_for(prop.model)
		for face in frames:
			var points := PackedVector3Array()
			var polygon := PackedVector2Array()
			var face_depth := 0.0
			var motion := _joint_angle(face.joint, stride)
			for vertex: Vector3 in face.points:
				var pivot: Vector3 = face.pivot
				var point := (vertex - pivot).rotated(Vector3.RIGHT, motion) + pivot
				point = point.rotated(Vector3.RIGHT, lean)
				var horizontal: Vector2 = Vector2(point.x, point.z).rotated(turn) + prop.position
				var camera_offset := horizontal - origin
				var z := facing.dot(camera_offset)
				if z <= 0.055:
					break
				points.append(Vector3(horizontal.x, point.y, horizontal.y))
				polygon.append(Vector2(WIDTH * 0.5 + right.dot(camera_offset) * focal / z,
					horizon + (EYE_HEIGHT - point.y) * focal / z))
				face_depth += z
			if polygon.size() != face.points.size():
				continue
			var normal := (points[1] - points[0]).cross(points[2] - points[0]).normalized()
			if normal.dot(eye - points[0]) <= 0.0:
				continue
			face_depth /= polygon.size()
			var shade := 0.67 + normal.dot(key_light) * 0.26
			var base: Color = face.color
			var color := base * Color(shade + lit, shade + lit * 0.7, shade + lit * 0.42)
			if face.lit:
				color = base * Color(0.91 + normal.y * 0.09, 0.90 + normal.x * 0.08, 0.88, 1.0)
			color = color.lerp(WALL_FOG, _fog(offset.length()))
			visible.append({"polygon": polygon, "depth": face_depth, "color": color})
	visible.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.depth > b.depth)
	triangle_points.clear()
	triangle_colors.clear()
	triangle_indices.clear()
	for face in visible:
		_draw_volume_face(face.polygon, face.depth, face.color)
	if not triangle_indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), triangle_indices, triangle_points, triangle_colors)


func _joint_angle(joint: String, stride: float) -> float:
	match joint:
		"left_leg", "right_arm":
			return stride
		"right_leg", "left_arm":
			return -stride
	return 0.0


func _draw_volume_face(points: PackedVector2Array, depth: float, color: Color) -> void:
	var left := float(WIDTH)
	var right := 0.0
	for point in points:
		left = minf(left, point.x)
		right = maxf(right, point.x)
	var first := maxi(0, floori(left))
	var last := mini(WIDTH, ceili(right))
	if first >= last:
		return
	var start := -1
	for x in range(first, last + 1):
		var shown := x < last and depth <= wall_depths[x] + 0.025
		if shown and start < 0:
			start = x
		elif not shown and start >= 0:
			if start == first and x == last:
				_draw_face_triangles(points, color)
			else:
				var slice := _clip_x(_clip_x(points, start, true), x, false)
				_draw_face_triangles(slice, color)
			start = -1


func _draw_face_triangles(points: PackedVector2Array, color: Color) -> void:
	for index in range(1, points.size() - 1):
		if absf((points[index] - points[0]).cross(points[index + 1] - points[0])) > 0.015:
			var first := triangle_points.size()
			triangle_points.append(points[0])
			triangle_points.append(points[index])
			triangle_points.append(points[index + 1])
			for offset in 3:
				triangle_indices.append(first + offset)
				triangle_colors.append(color)


func _clip_x(points: PackedVector2Array, x: float, keep_right: bool) -> PackedVector2Array:
	var clipped := PackedVector2Array()
	if points.is_empty():
		return clipped
	var previous := points[-1]
	var was_inside := previous.x >= x if keep_right else previous.x <= x
	for point in points:
		var is_inside := point.x >= x if keep_right else point.x <= x
		if was_inside != is_inside:
			clipped.append(previous.lerp(point, (x - previous.x) / (point.x - previous.x)))
		if is_inside:
			clipped.append(point)
		previous = point
		was_inside = is_inside
	return clipped
