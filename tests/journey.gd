extends SceneTree

const TICK := 1.0 / 60.0
const FOOTPRINT := 0.11
const CROSSINGS := [Vector2i(8, 9), Vector2i(21, 23), Vector2i(34, 35)]

var city: Node
var field: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	city.fresh=city.checkpoint.duplicate(true)
	city.set_physics_process(false)
	field = city.field
	assert(city.MAP_SIZE == Vector2i(52, 44))
	_check_river()
	_check_routes()
	await _check_exploration()
	_check_bells()
	_check_chapters()
	print("PASS: 52x44 city, 3 bridges, dry paths to all 7 encounters and exit, visited-only maps, checkpoint and victory")
	quit()


func _check_river() -> void:
	# Check the full width of the changing river, not just a single water sample.
	var river: Node = city.landscape
	for y in range(1, city.MAP_SIZE.y - 1):
		var span: Vector2i = river.river_bounds(y)
		var on_bridge := false
		for rows in CROSSINGS:
			if y >= rows.x and y <= rows.y:
				on_bridge = true
		for x in range(span.x, span.y + 1):
			var cell := Vector2i(x, y)
			assert(river.is_bridge(cell) == on_bridge)
			assert(river.is_water(cell) != on_bridge)
			if not on_bridge:
				assert(city._blocked(Vector2(cell) + Vector2(0.5, 0.5), FOOTPRINT))
	# Follow each bridge centerline from the west bank to the east bank.
	for rows in CROSSINGS:
		var span: Vector2i = river.river_bounds(rows.x)
		var pos := Vector2(span.x - 0.5, (rows.x + rows.y + 1) * 0.5)
		var step := Vector2(0.125, 0)
		assert(not city._blocked(pos, FOOTPRINT))
		for i in (span.y - span.x + 2) * 8:
			var moved: Vector2 = city._slide(pos, step, FOOTPRINT)
			assert(moved.is_equal_approx(pos + step), "Blocked crossing at %s" % [pos])
			pos = moved


func _check_routes() -> void:
	assert(city.Combat.WAVES.size() == 7)
	var destinations: Array[Vector2] = [city.EXIT]
	for encounter in city.Combat.WAVES:
		for actor in encounter[2]:
			destinations.append(Vector2(actor[2],actor[3]))
	for target in destinations:
		assert(not city._blocked(target, FOOTPRINT))
		field._path(target)
		var points: PackedVector2Array = field.route
		# An unsuccessful search may still return its requested destination.
		assert(points.size() > 1 and points[-1].is_equal_approx(target))
		var previous := Vector2i(city.START.floor())
		assert(Vector2i(points[0].floor()) == previous)
		var crossed := false
		for i in points.size():
			var cell := Vector2i(points[i].floor())
			assert(city._cell(cell) == 0 and not city.landscape.is_water(cell))
			if i > 0:
				assert((cell - previous).length_squared() == 1)
			crossed = crossed or city.landscape.is_bridge(cell)
			previous = cell
		if target.x > 22.0:
			assert(crossed)


func _check_exploration() -> void:
	var start := Vector2i(city.START.floor())
	assert(field.explored.size() == 1 and field.explored.has(start))
	# Actually cross a tile boundary, without using the teleport helpers.
	city.player = city.START + Vector2(0.0, 0.6)
	city._physics_process(TICK)
	city.player = city.START
	city._physics_process(TICK)
	assert(field.explored.size() == 2 and field.explored.has(start + Vector2i.DOWN))
	for spell in ["", "map:exit", "citymap"]:
		field.timers.clear()
		if spell != "":
			field.run(["지도", spell], 0, false)
		field.queue_redraw()
		await process_frame
		await process_frame
		assert(field.explored.size() == 2)
		assert(field._chart_known(field, city.START))
		assert(not field._chart_known(field, city.EXIT))
		var sheet: Image = field._chart.get_image()
		var blank := sheet.get_pixel(0, 0)
		for y in city.MAP_SIZE.y:
			for x in city.MAP_SIZE.x:
				var cell := Vector2i(x, y)
				var pixel: Vector2i = field.CHART_MARGIN + cell * field._chart_scale
				assert((sheet.get_pixelv(pixel) != blank) == field.explored.has(cell))
	field.timers.clear()


func _check_bells() -> void:
	var before: int = field.coins
	for item in field.items:
		if item.kind=="bell":
			city.player = item.pos
			field.interact()
			assert(not item.active)
	assert(field.bells==3 and field.coins==before+3 and field.active("rescue"))
	city.player_hp = 1
	field.wound(false)
	assert(city.player_hp==city.PLAYER_MAX_HP and not field.active("rescue"))
	city._restore_checkpoint()
	assert(field.bells==3 and field.coins==before+3 and field.active("rescue"))
	city.checkpoint = city.fresh.duplicate(true)
	city._restore_checkpoint()


func _check_chapters() -> void:
	# Walking directly to the final exit must not skip any encounters.
	city.player = city.EXIT
	city._physics_process(TICK)
	assert(not city.won)
	city.player = city.START
	var defeated := 0
	for wave in city.Combat.WAVES.size():
		var encounter: Array = city.Combat.WAVES[wave]
		assert(city.stage == encounter[0] and city.fight.wave == wave)
		assert(city.fight.alive() == encounter[2].size())
		for i in encounter[2].size():
			assert(city.fight.members[i].hp == encounter[2][i][1])
			city._damage_enemy(99,i)
			defeated += 1
			assert(city.fight.kills == defeated)
			assert(city.fight.alive() == encounter[2].size()-i-1)
		assert(city.fight.alive() == 0 and not city.won)
		for i in 100:
			city._physics_process(TICK)
		assert(not city.won)
		if wave == 0:
			var reward: int = city.loadout.card_at(1).catalog_id
			var coins: int = field.coins
			city.loadout.equip(1, null)
			city.cooldowns.fill(3.0)
			field.coins += 3
			city.player_hp = 0
			city.enemy_hp = 1
			city.player = city.EXIT
			city._restore_checkpoint()
			assert(city.fight.wave == 1 and city.player_hp == city.PLAYER_MAX_HP and not city.won)
			assert(city.player.is_equal_approx(city.START) and field.coins == coins)
			assert(city.loadout.card_at(1).catalog_id == reward)
			assert(city.cooldowns[1] == 0.0)
		elif wave in [2,4]:
			for id in city.loot.owned:
				assert(id<=200)
	assert(city.cleared() and city.fight.alive() == 0)
	city.player = city.EXIT
	city._physics_process(TICK)
	assert(city.won)
