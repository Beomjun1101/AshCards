extends SceneTree

const FX = preload("res://cards/spell_fx.gd")
const Library = preload("res://cards/card_library.gd")

# Compare actual geometry at several frames without colour, card art, IDs or
# random seeds. Two descriptions drawing the same motion must fail the test.
class Trace extends RefCounted:
	var shapes := []
	var transform := Transform2D.IDENTITY

	func draw_set_transform(at: Vector2, angle:=0.0, scale:=Vector2.ONE) -> void:
		transform = Transform2D(angle,scale,0.0,at)

	func draw_line(a: Vector2,b: Vector2,_tint: Color,w: float) -> void:
		shapes.append([transform*a,transform*b,w])

	func draw_rect(rect: Rect2,_tint: Color,_fill: bool,w: float) -> void:
		shapes.append([transform*rect,w])

	func draw_polyline(points: PackedVector2Array,_tint: Color,w: float) -> void:
		shapes.append([transform*points,w])

	func draw_circle(at: Vector2,r: float,_tint: Color) -> void:
		shapes.append([transform*at,r])

	func draw_colored_polygon(points: PackedVector2Array,_tint: Color) -> void:
		shapes.append([transform*points])


func _initialize() -> void:
	var library := Library.new()
	var distinct := {}
	var used := {}
	var counts := [0,0]
	assert(FX.Scores.SCORES.size()==331)
	for id in range(1,331):
		var card = library.by_id(id)
		for small in [true,false]:
			assert(FX.seal(id,small).get_width()>0)
		for combat in [true,false]:
			var beats := FX.Scores.score(id,combat)
			var plan: Array = card.battle if combat else card.explore
			if plan.size()==1:
				assert(beats.is_empty() and not combat)
				continue
			assert(beats.size()>=2)
			for action in beats: used[action] = true
			var frames := []
			for t in [0.14,0.39,0.57,0.83]:
				var trace := Trace.new()
				FX.play(trace,card,combat,Vector2.ZERO,1.0,t)
				assert(not trace.shapes.is_empty())
				frames.append(hash(trace.shapes))
			var name := str(id)+(" battle" if combat else " explore")
			assert(frames[0]!=frames[2],name+" is static")
			assert(not distinct.has(frames),name+" duplicates "+str(distinct.get(frames)))
			distinct[frames] = name
			counts[int(combat)] += 1
	assert(counts==[320,330] and distinct.size()==650)
	print("PASS: 330 combat and 320 exploration animations differ in geometry, ",used.size()," beats")
	quit()
