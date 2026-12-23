extends Node2D

const WIDTH := 320
const HEIGHT := 180
const EYE_HEIGHT := 0.51
const MIST := Color("#555e61")
const Architecture = preload("res://street_architecture.gd")
const Scenery = preload("res://district_scenery.gd")
const Props = preload("res://city_props.gd")
const FieldArt = preload("res://field_art.gd")
const FacadeArt = preload("res://facade_art.gd")
const CityModels = preload("res://pixel_city_models.gd")
const GROUND = preload("res://pixel_ground.gdshader")
const SETTS = preload("res://art/pixel_city/setts.png")
const FACADES := [
	preload("res://art/pixel_city/front_0.png"),
	preload("res://art/pixel_city/front_1.png"),
	preload("res://art/pixel_city/front_2.png"),
	preload("res://art/pixel_city/front_3.png"),
	preload("res://art/pixel_city/front_4.png"),
	preload("res://art/pixel_city/front_5.png"),
]
const WALL_HEIGHTS := [2.12, 2.26, 2.16, 2.08, 2.42, 2.30, 1.92, 2.55, 2.07, 3.36, 2.25, 2.12]

var world: Node2D
var camera := Camera3D.new()
var models := CityModels.new()
var buildings: Architecture
var props := Props.new()
var field_art := FieldArt.new()
var magic_positions := PackedVector2Array()
var eye := EYE_HEIGHT
var zoom := 0.0
var street_material := ShaderMaterial.new()
var ground_material: ShaderMaterial
var focal := 0.0


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	var mist := MIST
	if world.hall.inside:
		mist = world.hall.art.HAZE[world.chapter]
	elif world.chapter>0 and world.route_points.size()==14:
		buildings = Scenery.new()
		mist = Scenery.MISTS[world.chapter]
	else:
		buildings = Architecture.new()
	var atlas := Image.create_empty(48 * WALL_HEIGHTS.size(), 72, false, Image.FORMAT_RGBA8)
	var painter := FacadeArt.new()
	for id in WALL_HEIGHTS.size():
		var base: Image = FACADES[id].get_image() if id < FACADES.size() else null
		var image := painter.elevation(id + 1, base)
		atlas.blit_rect(image, Rect2i(0, 0, 48, 72), Vector2i(id * 48, 0))
	street_material.shader = GROUND
	street_material.set_shader_parameter("setts", SETTS)
	street_material.set_shader_parameter("facade_atlas", ImageTexture.create_from_image(atlas))
	street_material.set_shader_parameter("lamp_points", world.lamp_positions)
	street_material.set_shader_parameter("mist", Vector3(mist.r, mist.g, mist.b))
	if buildings is Scenery:
		street_material.set_shader_parameter("sky_light",Scenery.LIGHT[world.chapter])
		street_material.set_shader_parameter("road_tint",Scenery.PAVING[world.chapter])
	ground_material = street_material.duplicate()
	ground_material.set_shader_parameter("pavement", true)

	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = mist
	camera.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.near = 0.013
	camera.far = 13.0
	add_child(camera)
	camera.make_current()
	if world.hall.inside:
		add_child(world.landscape)
		add_child(world.hall.art)
		world.hall.art.furnish(world,street_material)
		street_material.set_shader_parameter("lamp_points",world.hall.art.lamps)
		street_material.set_shader_parameter("sky_light",Vector3(1.22,1.12,1.02))
		add_child(props)
		props.build(world, models, street_material)
		add_child(field_art)
		return
	var ground := MeshInstance3D.new()
	ground.mesh = world.landscape.ground_mesh(world.MAP_SIZE)
	add_child(world.landscape)
	world.landscape.build(world, street_material)
	ground.material_override = ground_material
	add_child(ground)
	add_child(buildings)
	buildings.build(world, WALL_HEIGHTS, street_material)
	add_child(props)
	props.build(world, models, street_material)
	add_child(field_art)
	field_art.build(world.field, street_material)


func update_view(at: Vector2, angle: float, fov: float, vertical_offset: float, light: float) -> void:
	# Keep the elevated eye just below the projecting shop signs.
	var target := EYE_HEIGHT
	if world.field.active("crouch"):
		target = 0.30
	elif world.field.active("high"):
		target = 0.633
	var blend := 1.0 - exp(-11.0 * get_process_delta_time())
	eye = lerpf(eye, target, blend)
	zoom = lerpf(zoom, 1.0 if world.field.active("zoom") else 0.0, blend)
	camera.fov = lerpf(fov, 49.0, zoom)
	focal = WIDTH * 0.5 / tan(deg_to_rad(camera.fov) * 0.5)
	camera.position = Vector3(at.x, eye, at.y)
	camera.rotation = Vector3(atan((vertical_offset - 4.67) / focal), -angle, 0)
	var lights: PackedVector2Array = world.field.magic_lights()
	if lights != magic_positions:
		magic_positions = lights
		street_material.set_shader_parameter("magic_lights", lights)
		ground_material.set_shader_parameter("magic_lights", lights)
	var tint: Color = world.light_tint
	for material in [street_material, ground_material]:
		material.set_shader_parameter("flame", light)
		material.set_shader_parameter("light_tint", Vector3(tint.r, tint.g, tint.b))
		material.set_shader_parameter("clearing", clampf(world.gust_time, 0.0, 1.0))
	props.sync(world)
	if buildings is Scenery:
		buildings.weather.set_shader_parameter("clock",world.field.elapsed)
	field_art.sync(world.field)
	if world.hall.inside:
		world.hall.art.sync(world)
	else:
		buildings.entrance.visible = world.cleared()
	queue_redraw()


func _draw() -> void:
	# Only the short-lived spell particles are drawn over the 3D scene.
	var ordered: Array[Dictionary] = world.visible_sprites()
	if ordered.is_empty():
		return
	var at := Vector2(camera.position.x, camera.position.z)
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return at.distance_squared_to(a.position) > at.distance_squared_to(b.position))
	for prop in ordered:
		var pos: Vector2 = prop.position
		var center := Vector3(pos.x, prop.elevation + prop.height * 0.5, pos.y)
		var depth := -camera.to_local(center).z
		if depth <= 0.05 or not world._has_path(at, pos):
			continue
		var image: Texture2D = prop.image
		var h: float = prop.height * focal / depth
		var size := Vector2(h * image.get_width() / image.get_height(), h)
		var tint: Color = prop.get("tint", Color(1,0.9,0.79))
		tint.a *= prop.get("opacity", 1.0)
		draw_texture_rect(image, Rect2(camera.unproject_position(center) - size*0.5, size), false, tint)
