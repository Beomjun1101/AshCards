extends RefCounted

const Scores = preload("res://cards/spell_scores.gd")
const Painter = preload("res://cards/spell_painter.gd")
const Face = preload("res://cards/common_face.gd")
const FIREBALL = preload("res://art/pixel_city/fireball.png")
const IMPACT = preload("res://art/pixel_city/fire_impact.png")
static var seals := {}


# Lift the two engraved subjects off the card without the paper or frame.
static func seal(id: int, secondary: bool) -> Texture2D:
	var which := -id if secondary else id
	if not seals.has(which):
		var subject: String = Face.PLATES[(id-1)/10].get_slice(" ",(id-1)%10).get_slice(".",int(secondary))
		var plate := Face.new()
		plate.key = Color("#fffcec")
		plate.wash = Color("#545063")
		plate.body = Color("#aaa9c2")
		plate.light = Color.WHITE
		plate.accent = Color("#fff7b6")
		plate._carve(subject)
		var bounds := plate.image.get_used_rect()
		seals[which] = ImageTexture.create_from_image(plate.image.get_region(bounds))
	return seals[which]


static func stamp(canvas: CanvasItem, image: Texture2D, pos: Vector2, diameter: float, tint: Color) -> void:
	var size := image.get_size()
	size *= diameter/maxf(size.x,size.y)
	canvas.draw_texture_rect(image,Rect2((pos-size*0.5).round(),size),false,tint)


static func hand(canvas: Control, card: Resource, center: Vector2, age: float, battle: bool) -> void:
	var beats := Scores.score(card.catalog_id,battle)
	if beats.is_empty() or age<=0 or age>=0.55:
		return
	var progress := age/0.55
	var color := Painter.pigment(beats[0],card.tint)
	var drift := Vector2(-19*progress,-23-44*progress)
	var glow := sin(progress*PI)
	var focus := center+drift
	# The motif drinks in light before it leaves the card.
	for i in 2:
		var d := Vector2.from_angle(i*PI+progress*3)
		stamp(canvas,seal(card.catalog_id,true),focus+d*(33-17*progress),10,Color(color,glow))
	stamp(canvas,seal(card.catalog_id,false),focus,17+glow*13,Color(color.lerp(Color.WHITE,0.37),glow))
	var brush := Painter.new()
	brush.canvas = canvas
	canvas.draw_set_transform(center,0,Vector2.ONE*0.86)
	brush.beat(beats[0],progress,card.tint,0.69)
	canvas.draw_set_transform(Vector2.ZERO)


# Beat offsets overlap so an attack such as falling ice -> shards never cuts
# to a blank frame. Later beats are given a separate place in the silhouette.
static func play(canvas: Object, card: Resource, battle: bool, pos: Vector2, scale: float, t: float) -> void:
	if t<=0 or t>=1: return
	var beats := Scores.score(card.catalog_id,battle)
	if beats.is_empty(): return
	var brush := Painter.new()
	brush.canvas = canvas
	if card.catalog_id==324:
		for j in 7:
			var local := (t-j*0.055)/0.60
			if local<=0 or local>=1: continue
			var a := -PI+PI*j/6
			var place := pos+Vector2(cos(a)*58,sin(a)*34+13)*scale
			canvas.draw_set_transform(place,0,Vector2.ONE*scale*0.31)
			brush.beat("gate",local,card.tint,0.95)
	var span := 0.78-0.095*(beats.size()-2)
	var offset := (1-span)/(beats.size()-1)
	for i in beats.size():
		var phase := (t-i*offset)/span
		if phase<=0 or phase>=1: continue
		var action := beats[i]
		var y := 0.0
		if action in ["ice","root","trap","scorch","tiles","steps","river","slide","thorn","brake","ripple"]:
			y = 9
		elif action in ["brand","eye","lamp","mark","sun","clock","hunt","fear","bell"]:
			y = -10
		if beats[0]=="scorch" and action=="flame":
			y = 19.0
		var mult := scale*(1.0 if i==0 else (0.78 if i%2 else 1.12))
		canvas.draw_set_transform(pos+Vector2(0,y*scale),0,Vector2.ONE*mult)
		brush.beat(action,phase,card.tint,1.0 if i==0 else 0.93)
	canvas.draw_set_transform(Vector2.ZERO)


static func flight(canvas: CanvasItem,card: Resource,base: Vector2,t: float,scale: float) -> void:
	var beats := Scores.score(card.catalog_id,true)
	var first := beats[0]
	var color := Painter.pigment(first,card.tint)
	var brush := Painter.new()
	brush.canvas = canvas
	var lanes := 3 if first in ["rain","split","fork","spark","bolt"] or card.battle.has("triple") else 1
	for i in lanes:
		var arc := sin(t*PI)
		var shift := Vector2((i-(lanes-1)*0.5)*24*arc,-10*arc)
		match first:
			"rain","slam","bolt","rise","beam":
				shift.y = -52*(1-t)+i*5
			"left","right","turn","mirror","blade","spear":
				shift.x = (1 if first=="right" else -1)*40*arc
			"wire","vortex","spin","gear","wind","pull","echo":
				shift += Vector2.from_angle(t*TAU)*arc*18
			"trap","scorch","root","vine","river","tiles","steps","slide":
				shift.y = 22*arc
		var point := base+shift*scale
		canvas.draw_set_transform(point,0,Vector2.ONE*scale)
		if first=="rain" and beats[1]=="ice":
			if i==1:
				brush.beat("rain",t*0.6+0.1,card.tint,0.42)
			brush.light = Color("#edfdff")
			brush.ink = Color("#89deff")
			brush.jewel(Vector2.ZERO,Vector2(4,16))
		elif first=="blaze":
			stamp(canvas,FIREBALL,Vector2.ZERO,20,card.tint)
		else:
			canvas.draw_set_transform(point,0,Vector2.ONE*scale*(0.36 if lanes>1 else 0.56))
			brush.beat(first,0.14+t*0.58,card.tint,1)
		canvas.draw_set_transform(Vector2.ZERO)
		if lanes==1:
			stamp(canvas,seal(card.catalog_id,false),point,14*scale,Color(color,0.94))


static func street(view: Node2D) -> void:
	var c = view.world
	if c.shot_duration>0 and c.shot_card and c.shot_card.catalog_id!=1:
		var t := clampf((c.shot_age+c.render_fraction)/c.shot_duration,0,1)
		var p: Vector2 = c.shot_origin.lerp(c.shot_target,t)
		var at := Vector3(p.x,lerpf(0.34,0.29,t),p.y)
		var depth: float = -view.camera.to_local(at).z
		if depth>0.055 and c._has_path(c.render_player,p):
			flight(view,c.shot_card,view.camera.unproject_position(at),t,clampf(view.focal*0.007/depth,0.65,1.6))
	if c.fire_effect>0 and c.impact_card:
		var beats := Scores.score(c.impact_card.catalog_id,true)
		var height := 0.29
		if beats[0] in ["root","scorch","trap","ice","river","thorn","tiles","steps"]:
			height = 0.17
		elif beats[0] in ["brand","eye","lamp","mark","hunt","fear"]:
			height = 0.39
		var at := Vector3(c.fire_impact.x,height,c.fire_impact.y)
		var depth: float = -view.camera.to_local(at).z
		if depth>0.055 and c._has_path(c.render_player,c.fire_impact):
			var p: Vector2 = view.camera.unproject_position(at)
			var progress := clampf(1.0-(c.fire_effect-c.render_fraction)/c.impact_duration,0,1)
			var size := clampf(view.focal*0.0085/depth,0.56,1.5)
			if c.impact_card.catalog_id==1 and progress<0.48:
				stamp(view,IMPACT,p,(20+progress*42)*size,Color(c.impact_card.tint,1-2*progress))
			var center := p
			if beats[0] in ["heal","band","tea","shield","dome","rest","parry","purify","anchor"]:
				# Player-side protection and healing open from the casting hand.
				center = Vector2(225,133).lerp(Vector2(189,112),smoothstep(0,0.58,progress))
				size = 1.0
			play(view,c.impact_card,true,center,size,progress)
			if progress<0.64 and not c.splash_points.is_empty():
				_splash(view,p,size,progress)
	if c.explore_fx>0 and c.explore_card:
		var progress := clampf(1.0-(c.explore_fx-c.render_fraction)/c.explore_duration,0,1)
		var at := Vector3(c.explore_at.x,0.34,c.explore_at.y)
		var point := Vector2(195,108)
		if view.camera.to_local(at).z< -0.2 and c._has_path(c.render_player,c.explore_at):
			var projected: Vector2 = view.camera.unproject_position(at)
			point = projected.clamp(Vector2(65,55),Vector2(228,123))
		play(view,c.explore_card,false,point,0.92,progress)


# Use the exact recipients recorded by the damage pass, including lethal hits.
static func _splash(view: Node2D, origin: Vector2, size: float, t: float) -> void:
	var c = view.world
	var brush := Painter.new()
	brush.canvas = view
	var beats := Scores.score(c.impact_card.catalog_id,true)
	var lightning := "bolt" in beats
	for point in c.splash_points:
		var at := Vector3(point.x,0.29,point.y)
		if view.camera.to_local(at).z>= -0.12 or not c._has_path(c.render_player,point):
			continue
		var target: Vector2 = view.camera.unproject_position(at)
		if not Rect2(-50,-50,420,280).has_point(target): continue
		var phase := t/0.64
		if lightning:
			var last := origin
			for j in range(1,9):
				var p := origin.lerp(target,j/8.0)
				if j<8: p.y += sin(j*3.8+floorf(phase*6))*8
				view.draw_line(last,p,Color(Painter.GOLD,1-phase),3.2)
				view.draw_line(last,p,Color(Color.WHITE,1-phase),1.2)
				last = p
		view.draw_set_transform(target,0,Vector2.ONE*size*0.47)
		brush.beat(beats[0],phase,c.impact_card.tint,0.82)
		view.draw_set_transform(Vector2.ZERO)
