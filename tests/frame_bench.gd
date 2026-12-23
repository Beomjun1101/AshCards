extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for frame in 12:
		await RenderingServer.frame_post_draw
	var started := Time.get_ticks_usec()
	var stamps: Array[float] = []
	for frame in 90:
		var x := sin(frame * 0.053) * 0.34
		city.player = Vector2(10.94 + x, 24.65 - frame * 0.014)
		city.angle = -0.11 + sin(frame * 0.057) * 0.13
		var before := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		stamps.append((Time.get_ticks_usec() - before) / 1000.0)
	stamps.sort()
	var seconds := (Time.get_ticks_usec() - started) / 1000000.0
	print("BENCH: %.1f FPS, median %.1f ms, p95 %.1f ms over 90 rendered frames" % [
		90.0 / seconds, stamps[45], stamps[85]])
	quit()
