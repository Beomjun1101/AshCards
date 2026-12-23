extends RefCounted

const Links = preload("res://cards/resonance.gd")
const SHAPES := [
	["....+....","...+#+...","...##..+.","..###.+#.",".+#####++","+###@###+","+##@@@##+","++#@@@#+.","..+###+.."],
	["....@....","...#@+...","...#@+...","..##@++..","..#@@#+..","..+#@#+..","...+@#...","...+@....","....#...."],
	[".....##@.","....##@..","...##@...","..##@++..",".#@@@@@@.","....+@#..","...+@#...","..+@#....","..@......"],
	[".........",".....+++.",".+##@@@#+","....+...#",".......#+","..+##@@..","@@@@#....",".........","........."],
	["...###...","##@@@@@##","#@+...+@#","#@..#..@#","#@..@..@#",".#@...@#.",".+#@.@#+.","..+#@#+..","....#...."],
	[".........","...###...","...#@#...",".###@###.",".#@@@@@#.",".###@###.","...#@#...","...###...","........."],
	["...+##...","..##+....",".#@+.....","+#@+...#.","#@@+..#@#","+#@+...#.",".#@@#....","..#@@###.","...+###.."],
	["...##+...","..#...#..",".#+...+#.","#...@...#","#..@@@..#","#...@...#",".#+...+#.","..#...#..","...+##..."]
]
static var icons := {}


static func icon(style: int) -> Texture2D:
	if not icons.has(style):
		var image := Image.create(9,9,false,Image.FORMAT_RGBA8)
		for y in 9:
			for x in 9:
				var dot: String = SHAPES[style][y][x]
				if dot!=".":
					image.set_pixel(x,y,{"@":Color.WHITE,"#":Links.COLORS[style],"+":Color(Links.COLORS[style].darkened(0.25),0.72)}[dot])
		icons[style] = ImageTexture.create_from_image(image)
	return icons[style]


static func hand(canvas: Control, card: Resource, center: Vector2, age: float, battle: bool) -> void:
	var plan: Array = card.battle if battle else card.explore
	var style := Links.style(plan)
	var t := clampf((age-0.04)/0.49,0,1)
	if t<=0 or t>=1:
		return
	var size := floorf(13+sin(PI*t)*9)
	var color: Color = Links.COLORS[style]
	var alpha := sin(t*PI)
	var stamp := center+Vector2(0,-23-24*t)
	canvas.draw_texture_rect(icon(style),Rect2((stamp-Vector2.ONE*size*0.5).round(),Vector2.ONE*size),false,Color(Color.WHITE,alpha))
	var count: int = 6+card.rank+card.catalog_id%3
	for j in count:
		var a: float = TAU*j/count+card.catalog_id*0.25
		var dir := Vector2.from_angle(a)
		var pos := center
		match style:
			0: pos += Vector2(dir.x*22,(dir.y-1.4)*33*t)
			1: pos += dir*(22+23*t)
			2:
				pos += dir*(18+19*t)
				var tip := pos+dir*11
				canvas.draw_polyline(PackedVector2Array([pos.round(),(pos+dir*6+dir.orthogonal()*4).round(),tip.round()]),Color(color,alpha),1.5)
			3: pos += Vector2.from_angle(a+t*5)*Vector2(43,22)*t
			4: pos += Vector2.from_angle(a)*(49-t*24)
			5: pos += Vector2(dir.x*36,dir.y*16-45*t)
			6: pos += Vector2.from_angle(a-t*3)*(48-38*t)
			7: pos += dir*(16+38*t)
		var scale := 4 if j%2 else 7
		canvas.draw_texture_rect(icon(style),Rect2(pos.round(),Vector2.ONE*scale),false,Color(Color.WHITE,alpha*0.86))


static func particle(props: Array[Dictionary], style: int, point: Vector2, altitude: float, size: float, alpha: float) -> void:
	props.append({"position":point,"image":icon(style),"height":size,"elevation":altitude-size*0.5,
		"tint":Color.WHITE,"opacity":alpha})


static func trail(c: Node, props: Array[Dictionary], t: float) -> void:
	var card = c.shot_card
	var style := Links.style(card.battle)
	var side: Vector2 = (c.shot_target-c.shot_origin).normalized().orthogonal()
	var lanes := 3 if card.battle.has("triple") or card.battle.has("storm") else (2 if style in [1,3,6] else 1)
	var twist: float = 0.7*card.catalog_id
	for j in lanes:
		for k in 6:
			var f := t-k*0.065
			if f<0:
				break
			var center: Vector2 = c.shot_origin.lerp(c.shot_target,f)
			var offset := sin(f*PI)*(j-(lanes-1)*0.5)*0.26
			var height := 0.36+sin(f*PI)*0.08
			match style:
				1: height += sin(PI*f)*0.13
				2: offset += sin(f*35+twist)*0.062*sin(f*PI)
				3,6:
					var a := j*PI+twist+f*TAU
					offset = cos(a)*0.14*sin(f*PI)
					height += sin(a)*0.12*sin(f*PI)
				4: height = 0.38
				5: height += sin(PI*f)*0.20
				7: offset += sin(f*TAU+twist)*0.08
			particle(props,style,center+side*offset,height,0.16+0.009*card.rank if k==0 else 0.074-0.009*k,1.0-k*0.14)


static func impact(c: Node,props: Array[Dictionary],t: float) -> void:
	var card = c.shot_card
	var style := Links.style(card.battle)
	var origin: Vector2 = c.fire_impact
	var side: Vector2 = (origin-c.player).normalized().orthogonal()
	var u := 1.0-pow(1.0-t,2.0)
	var count: int = 8+card.rank+card.catalog_id%4
	particle(props,style,origin,0.4,0.22+u*0.26,1-t)
	for j in count:
		var a: float = j*TAU/count+card.catalog_id*0.79
		var d := Vector2.from_angle(a)
		var pos := origin+d*0.35*u
		var h := 0.33
		match style:
			0: h += sin(t*PI)*(0.14+0.11*(j%3))
			1:
				pos = origin+d*0.24
				h = 0.05+u*(0.18+0.15*(j%4))
			2:
				pos = origin+side*(sin(j*4.3)*0.10+0.28*t*d.x)
				h = 0.25+j*0.075
			3: pos = origin+Vector2.from_angle(a+u*3)*u*0.43
			4: pos = origin+side*d.x*u*0.33; h += d.y*u*0.34
			5: h = 0.07+t*0.62+0.08*d.y
			6: pos = origin+d*(1-u)*0.48; h += 0.25*d.y
			7: pos = origin+side*d.x*u*0.53; h += d.y*u*0.23
		particle(props,style,pos,h,0.09+0.025*(j%3),1.0-t*t)
