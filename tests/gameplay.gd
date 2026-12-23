extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func _run() -> void:
	var scene_path: String = ProjectSettings.get_setting("application/run/main_scene")
	var city = load(scene_path).instantiate()
	root.add_child(city)
	await physics_frame
	assert(city is Node2D and city.find_children("*", "Node3D", true, false).is_empty())
	for label in city.status.get_parent().get_children():
		if label is Label:
			assert(label.get_rect().end.x <= 469.0)
			assert(label.get_theme_font("font").has_char("이".unicode_at(0)))
	assert(city.loadout.card_at(0).title == "타오르는 빛")
	assert(city.street.get_parent().size == Vector2i(320, 180))
	assert(city.street.WALL_HEIGHTS[0] > city.street.EYE_HEIGHT * 4.0)
	assert(city._blocked(Vector2(10.12, 22.83), 0.11))
	assert(not city.street.models.faces_for("lamp").is_empty())
	assert(not city.street.models.faces_for("warden").is_empty())
	var hit: Vector4 = city.trace(city.player, Vector2.LEFT)
	assert(hit.z > 0 and hit.x >= 0.919 and hit.x < 1.23)
	assert(city._slide(Vector2(10.16 - (hit.x - 0.92), 24.65), Vector2(-0.08, 0), 0.11).x >= 10.15 - (hit.x - 0.92))
	assert(city._has_path(Vector2(4.5, 22.5), Vector2(11.5, 22.5)))

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_key(KEY_W, true)
	for i in range(20):
		await physics_frame
	assert(city.velocity.length() > 1.27 and city.velocity.length() < 1.29)
	var walking := city.velocity.length() as float
	var y := city.player.y as float
	_key(KEY_SHIFT, true)
	for i in range(20):
		await physics_frame
	assert(city.velocity.length() > walking + 0.89 and city.fov > 83 and city.player.y < y - 0.55)
	_key(KEY_SHIFT, false)
	_key(KEY_W, false)
	for i in range(20):
		await physics_frame

	city.player = city.START
	city.enemy = Vector2(11.0, 20.22)
	city.enemy_windup = 0.0
	city.enemy_recovery = 0.0
	city.enemy_heading = -2.42
	city.patrol_pause = 1.0
	city.angle = -0.10
	city._request_cast(0)
	for i in range(19):
		await physics_frame
	await process_frame
	assert(city.light_time > 7.0 and not city.in_combat and city.active_cast_slot == 0)
	for i in range(49):
		await physics_frame
	assert(city.active_cast_slot == -1)
	city.player = Vector2(11.0, 21.8)
	city.enemy = Vector2(11.0, 20.22)
	city.enemy_recovery = 0.0
	city.enemy_windup = 0.0
	city.player_hp = city.PLAYER_MAX_HP
	for i in range(4):
		await physics_frame
	assert(city.in_combat)
	for hp in [4, 2, 0]:
		city._request_cast(0)
		for i in range(13):
			await physics_frame
		assert(city.shot_duration > 0.0)
		assert(city.enemy_hp == hp + 2)
		for i in range(40):
			await physics_frame
		assert(city.enemy_hp == hp)
	assert(not city.in_combat and city.loadout.card_at(0) != null)
	print("PASS: hybrid 320x180 view, wall distance and collision, side route, sprint, card light and three combat casts")
	quit()
