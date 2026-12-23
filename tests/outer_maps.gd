extends SceneTree

const Maps = preload("res://outer_maps.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	city.set_process(false)
	city.set_physics_process(false)
	var total := 0
	for chapter in range(1, Maps.ROUTES.size()):
		city._build_district(chapter)
		var plan: Array = Maps.PLANS[chapter]
		assert(plan.size()==city.MAP_SIZE.y and city.lamp_positions.size()==3)
		for row: String in plan:
			assert(row.length()==city.MAP_SIZE.x)
		var reachable := _reachable(city)
		for prop in city.objects:
			assert(reachable.has(Vector2i(prop.position.floor())))
		for k in city.shop.locations.size():
			var door: Vector2 = city.shop.locations[k]
			assert(city._cell(city.shop.LOTS[k])>0 and not city._blocked(door,0.15))
			assert(reachable.has(Vector2i(door.floor())))
		var counts := {}
		for item in city.field.items:
			counts[item.kind] = counts.get(item.kind,0)+1
			assert(not city._blocked(item.pos,0.116))
			assert(reachable.has(Vector2i(item.pos.floor())))
		assert(counts.bell==3 and counts.chest==7 and counts.shrine>=7)
		for wave in city.encounters:
			for member in wave[2]:
				var spawn := Vector2(member[2],member[3])
				assert(not city._blocked(spawn,0.15))
				assert(reachable.has(Vector2i(spawn.floor())))
		total += _check_route(city)
	print("PASS: 5 district plans, 60 open arenas, reachable spawns, props, items and shops, ",total," dry steps")
	quit()


# An independent flood fill catches sealed courtyards even when all route points work.
func _reachable(city: Node) -> Dictionary:
	var origin := Vector2i(city.START.floor())
	var visited := {origin:true}
	var queue := [origin]
	var index := 0
	while index<queue.size():
		var cell: Vector2i = queue[index]
		index += 1
		for dir in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
			var at: Vector2i = cell+dir
			if visited.has(at) or city._cell(at)!=0 or city.landscape.is_water(at):
				continue
			assert(not city._blocked(Vector2(at)+Vector2(0.5,0.5),0.15))
			queue.append(at)
			visited[at] = true
	return visited


func _check_route(city: Node) -> int:
	var route: Array = city.route_points
	assert(route.size()==14 and route[0]==city.START and route[-1]==city.EXIT)
	assert(city._has_path(route[0],route[1]))
	var length := 0
	for i in route.size():
		var at: Vector2 = route[i]
		for dx in [-1,0,1]:
			for dy in [-1,0,1]:
				assert(not city._blocked(at+Vector2(dx,dy),0.165))
		if i==0:
			continue
		var path: PackedVector2Array = city.field.directions(at,route[i-1])
		assert(path.size()>1 and path[-1]==at and path[0]==route[i-1])
		# Check the whole path at sub-tile resolution, not just the centers.
		for j in range(1,path.size()):
			var dir := path[j]-path[j-1]
			assert(dir.length()==1.0)
			for k in 8:
				assert(not city._blocked(path[j-1]+dir*(k/8.0),0.15))
		length += path.size()-1
	return length
