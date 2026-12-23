extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


# Advance fixed steps without waiting for rendered frames or wall-clock time.
func _advance(city: Node, ticks: int) -> void:
	for i in ticks:
		city._physics_process(1.0 / 60.0)


func _run() -> void:
	var scene_path: String = ProjectSettings.get_setting("application/run/main_scene")
	var city = load(scene_path).instantiate()
	root.add_child(city)
	city.set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await physics_frame
	assert(city.street.camera is Camera3D and city.street.camera.current)
	assert(city.street.get_parent().size == Vector2i(320, 180))
	for label in city.status.get_parent().get_children():
		if label is Label:
			assert(label.get_rect().end.x <= 469.0)
			assert(label.get_theme_font("font").has_char("이".unicode_at(0)))
	var starter = city.loadout.card_at(0)
	assert(starter.rank == 0 and starter.catalog_id >= 1 and starter.catalog_id <= 200)
	for slot in range(1, 5):
		assert(city.loadout.card_at(slot) == null)
	assert(city.lamp_positions.size() == 3)
	assert(city._blocked(Vector2(10.12, 22.83), 0.11))
	var hit: Vector4 = city.trace(city.player, Vector2.LEFT)
	assert(hit.z > 0 and hit.x >= 0.919 and hit.x < 1.23)
	var beside := Vector2(city.player.x - hit.x + 0.16, city.player.y)
	assert(city._slide(beside, Vector2(-0.08, 0), 0.11).x == beside.x)
	assert(city._has_path(Vector2(4.5, 22.5), Vector2(11.5, 22.5)))

	_key(KEY_W, true)
	_advance(city, 20)
	assert(city.velocity.length() > 1.27 and city.velocity.length() < 1.29)
	var walking := city.velocity.length() as float
	var y := city.player.y as float
	_key(KEY_SHIFT, true)
	_advance(city, 20)
	assert(city.velocity.length() > walking + 0.89 and city.fov > 83 and city.player.y < y - 0.55)
	_key(KEY_SHIFT, false)
	_key(KEY_W, false)
	_advance(city, 20)

	# Pin one card only for reproducible checks of the light and projectile.
	var fire = city.library.by_id(1)
	assert(city.loadout.equip(0, fire))
	city.loot.start(city,1,837)
	city.player = city.START
	city._request_cast(0)
	assert(city.cooldowns[0] == 5.0)
	_advance(city, 11)
	assert(city.light_time == 1.0 and not city.in_combat)
	_advance(city, 61)
	assert(city.active_cast_slot == -1 and city.light_time == 0.0)
	city._request_cast(0)
	assert(city.active_cast_slot == -1 and city.cooldowns[0] > 3.7)
	city._tick_timers(4.0)
	assert(city.cooldowns[0] == 0.0)
	city.player = Vector2(11.0, 21.8)
	_advance(city, 2)
	assert(city.in_combat)
	for hp in [4, 2, 0]:
		city._request_cast(0)
		_advance(city, 13)
		assert(city.shot_duration > 0.0 and city.enemy_hp == hp + 2)
		assert(city.visible_sprites()[0].tint == fire.tint)
		_advance(city, 30)
		assert(city.enemy_hp == hp and city.loadout.card_at(0) == fire)
		if hp > 0:
			city._tick_timers(5.0)
	assert(not city.in_combat and city.enemy_hp == 0 and not city.won)
	assert(city.loadout.card_at(1) != null and city.loadout.card_at(1) != fire)
	# A combat-only card cannot spend a cooldown in town.
	city.loadout.equip(1,city.library.by_id(64))
	city._request_cast(1)
	assert(city.active_cast_slot==-1 and city.cooldowns[1]==0.0)
	city.loadout.equip(1,city.library.by_id(2))
	city._request_cast(1)
	assert(city.active_cast_slot == 1 and city.cooldowns[0] > 0.0 and city.cooldowns[1] == 5.0)
	_advance(city, 45)
	assert(not city._blocked(city.EXIT, 0.11))
	city.player = city.EXIT
	_advance(city, 1)
	assert(not city.won)
	_advance(city,60)
	assert(city.fight.wave==1 and city.fight.alive()==2)
	city.player = Vector2(11.52,23.92)
	_key(KEY_F,true)
	_key(KEY_F,false)
	assert(city.loadout.card_at(2).rank==1)
	var hp: int = city.enemy_hp
	var before: float = city.cooldowns[0]
	_key(KEY_C,true)
	_key(KEY_C,false)
	assert(city.codex.visible)
	_advance(city,25)
	assert(city.cooldowns[0]==before)
	_key(KEY_5,true)
	_key(KEY_5,false)
	_key(KEY_T,true)
	_key(KEY_T,false)
	await process_frame
	var trial = root.get_child(-1)
	assert(trial!=city and trial.practice_id==321 and trial.loadout.card_at(0).catalog_id==321)
	assert(trial.player==city.START and city.process_mode==Node.PROCESS_MODE_DISABLED)
	_key(KEY_R,true)
	_key(KEY_R,false)
	await process_frame
	assert(city.visible and city.enemy_hp==hp and city.loadout.card_at(0)==fire)
	assert(not city.codex.visible and city.process_mode==Node.PROCESS_MODE_INHERIT)
	print("PASS: movement, random common, light, cooldowns, combat, reward, treasure, codex practice and return")
	quit()
