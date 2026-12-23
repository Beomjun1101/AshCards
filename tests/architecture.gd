extends SceneTree

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	var walls := 0
	var water := 0
	var bridges := 0
	var styles := {}
	var trades := {}
	for y in city.MAP_SIZE.y:
		for x in city.MAP_SIZE.x:
			var t := Vector2i(x, y)
			var center := Vector2(t) + Vector2(0.5,0.5)
			if city.landscape.is_water(t):
				assert(city._blocked(center, 0.11) and not city.landscape.is_bridge(t))
				water += 1
			elif city.landscape.is_bridge(t):
				assert(not city._blocked(center, 0.11))
				bridges += 1
			if city._cell(t) == 0:
				continue
			for d in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
				if city._cell(t + Vector2i(d)) != 0:
					continue
				var pos: Vector2 = Vector2(t) + Vector2(0.5, 0.5) + d
				var hit: Vector4 = city.trace(pos, -d)
				assert(hit.z == city._cell(t))
				assert(hit.x >= 0.4999 and hit.x <= 0.7901)
				assert(city._blocked(pos-d*(hit.x+0.01), 0.001))
				var outside: Vector2 = pos-d*(hit.x-0.01)
				assert(city._blocked(outside, 0.001) == city.landscape.is_water(Vector2i(outside.floor())))
				styles[hit.z] = true
				var trade: String = city.street.buildings.trade_at(t)
				assert(not trade.is_empty())
				trades[trade] = true
				walls += 1
	assert(bridges == 41 and water > 190)
	# The three continuous lanes cross both quays without stepping into water.
	for z in [9.0,22.5,35.0]:
		for step in 81:
			assert(not city._blocked(Vector2(22+step*0.1,z),0.11))
	assert(styles.size() >= 11 and trades.size() > styles.size())
	var buildings = city.street.buildings
	assert(buildings.face_count == walls)
	var instances := 0
	for section in buildings.sections:
		instances += section.multimesh.instance_count
		var bounds: AABB = section.multimesh.mesh.get_aabb()
		assert(bounds.size.z > 0.6 and bounds.size.y > 1.8)
	assert(instances == walls)
	var art = city.street.field_art
	assert(art.pieces.size() == city.field.items.size() and not art.pieces.is_empty())
	for i in art.pieces.size():
		var instance: MeshInstance3D = art.pieces[i]
		assert(instance.mesh != null and instance.visible == city.field.items[i].active)
		assert(Vector2(instance.position.x, instance.position.z) == city.field.items[i].pos)
	city.field.items[0].active = false
	assert(not buildings.entrance.visible)
	city.enemy_hp = 0
	city._update_screen()
	assert(not art.pieces[0].visible)
	assert(not buildings.entrance.visible and not city.street.props.warden.visible)
	city._reset_watch(6)
	for m in city.fight.members:
		m.hp = 0
	city._update_screen()
	assert(buildings.entrance.visible)
	print("PASS: ", walls, " walls, ", styles.size(), " elevations, ", trades.size(), " trades, ", water, " water and ", bridges, " bridge cells, field items and exit")
	quit()
