extends Control

const Front = preload("res://shop_exterior.gd")
const Interior = preload("res://shop_interior.gd")
const TITLES := ["황동 모루", "잿물강 교역소", "달맞이 약방"]
const LOTS := [Vector2i(9,23),Vector2i(18,20),Vector2i(35,24)]
const NORMALS := [Vector2.RIGHT,Vector2.DOWN,Vector2.UP]
const SERVICES := ["카드 보관함", "보물함 길 안내", "약초 치료", "전투 각인"]
const GUIDE_COST := 2
const UPGRADES := [4,7,10]
const PAPER := Color("#eadcc2")
const GOLD := Color("#e4b36c")
const DULL := Color("#b1a390")
const WOOD := Color("#533e32")
const INK := Color("#14151b")
const LINE := Color("#806041")
const JADE := Color("#95c7b3")
const ROSE := Color("#df9082")
const FIRST := 46
const ROW := 34

var locations: Array[Vector2] = [Vector2(10.36,23.5),Vector2(18.5,21.32),Vector2(35.5,23.68)]
var exterior := Front.new()
var district := 0
var selected := 0
var chest := -1
var _city: Node
var _font: Font
var _note := ""
var _portraits := {}
var _cursor := Input.MOUSE_MODE_VISIBLE


func setup(city: Node, font: Font) -> void:
	chest = -1
	_city = city
	_font = font
	size = Vector2(480,270)
	z_index = 22
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	if not _city.collection.visibility_changed.is_connected(queue_redraw):
		_city.collection.visibility_changed.connect(queue_redraw)
	if not _city.field.sites.is_empty():
		_city.field.sites["shop"] = locations.duplicate()


func build_exterior(parent: Node, material: ShaderMaterial) -> void:
	parent.add_child(exterior)
	exterior.build(_city,material,LOTS,NORMALS)
	for i in LOTS.size():
		parent.buildings.trades[LOTS[i]] = TITLES[i]


func nearby() -> int:
	if _city.hall.inside or _city.in_combat or _city.won or _city.player_hp<=0 or _city.practice_id>0:
		return -1
	for i in locations.size():
		var delta: Vector2 = _city.player-locations[i]
		if delta.length_squared()<0.51 and delta.dot(NORMALS[i])>-0.49 and _city._has_path(_city.player,locations[i]):
			return i
	return -1


func open_at(index: int) -> void:
	if visible or index<0 or index!=nearby():
		return
	district = index
	selected = 0
	_note = ""
	_cursor = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not _portraits.has(index):
		_portraits[index] = Interior.new().paint(index)
	_city.sound.cue("page")
	show()
	queue_redraw()


func close() -> void:
	if not visible:
		return
	hide()
	Input.mouse_mode = _cursor
	_city.sound.cue("page")


# Store the field index because a card can pull a chest to a new position.
func snapshot() -> Dictionary:
	return {"chest":chest}


func restore(data: Dictionary) -> void:
	close()
	chest = data.get("chest",-1)


func target_chest() -> Vector2:
	if _city.hall.inside or chest<0 or chest>=_city.field.items.size():
		return Vector2.INF
	var item: Dictionary = _city.field.items[chest]
	return item.pos if item.active and item.kind=="chest" else Vector2.INF


func chest_opened(item: Dictionary) -> void:
	if chest>=0 and chest<_city.field.items.size() and is_same(item,_city.field.items[chest]):
		chest = -1
		if _city.tracking==4:
			_city.track(0)


func _nearest_chest() -> int:
	var best := -1
	var shortest := INF
	for i in _city.field.items.size():
		var item: Dictionary = _city.field.items[i]
		if not item.active or item.kind!="chest":
			continue
		var route: PackedVector2Array = _city.field.directions(item.pos)
		# directions() returns the destination alone if no street reaches it.
		if route.size()==1 and item.pos.floor()!=_city.player.floor():
			continue
		var distance: float = _city.player.distance_to(route[1] if route.size()>1 else item.pos)
		for step in range(2,route.size()):
			distance += route[step-1].distance_to(route[step])
		if distance<shortest:
			shortest = distance
			best = i
	return best


func _price(item: int) -> int:
	match item:
		1: return 0 if target_chest().is_finite() else GUIDE_COST
		2: return 1
		3: return UPGRADES[_city.weapon_level] if _city.weapon_level<UPGRADES.size() else 0
	return 0


func _pick(index: int) -> void:
	selected = index
	_note = ""
	queue_redraw()


func handle_key(key: Key) -> void:
	if not visible:
		return
	if key==KEY_ESCAPE or key==KEY_F:
		close()
		return
	if key in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
		var step := -1 if key in [KEY_UP,KEY_W] else 1
		_pick(wrapi(selected+step,0,SERVICES.size()))
		return
	if key>=KEY_1 and key<=KEY_4:
		_pick(key-KEY_1)
	elif key in [KEY_5,KEY_6]:
		# Legacy healing and engraving hotkeys.
		_pick(key-KEY_5+2)
	elif key not in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		return
	_use()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	if not click and not event is InputEventMouseMotion:
		return
	var point: Vector2 = event.position
	if Rect2(205,FIRST,264,SERVICES.size()*ROW).has_point(point):
		var row := int((point.y-FIRST)/ROW)
		if row!=selected:
			_pick(row)
		if click:
			_use()
	elif click and Rect2(394,240,86,30).has_point(point):
		close()
	elif click and Rect2(329,240,65,30).has_point(point):
		_city.collection.open_rewards()
	elif click and Rect2(202,240,127,30).has_point(point):
		_use()
	if click:
		accept_event()


func _use() -> void:
	queue_redraw()
	var cost := _price(selected)
	if selected==0:
		_city.collection.open_storage("shop")
		return
	if selected==2 and _city.player_hp>=_city.PLAYER_MAX_HP:
		_note = "체력이 이미 가득 찼습니다."
		return
	if selected==3 and cost==0:
		_note = "모든 각인을 마쳤습니다."
		return
	var target := chest
	if selected==1 and cost>0:
		target = _nearest_chest()
		if target<0:
			_note = "이 지역에 안내할 보물함이 없습니다."
			return
	if _city.field.coins<cost:
		_note = "동전 %d개가 더 필요합니다." % (cost-_city.field.coins)
		return
	match selected:
		1:
			chest = target
			_city.track(4)
			_note = "가게를 나서면 길 안내가 시작됩니다."
		2:
			_city.player_hp += 1
			_note = "체력 회복    %d / %d" % [_city.player_hp,_city.PLAYER_MAX_HP]
		3:
			_city.weapon_level += 1
			_note = "전투 각인 완료    피해 +%d" % _city.weapon_level
	_city.field.coins -= cost
	_city.sound.cue("heal" if selected==2 else ("coin" if cost>0 else "page"))


func _text(x: int, y: int, message: String, color: Color, px := 11) -> void:
	draw_string(_font,Vector2(x,y),message,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)


func _rule(x: int,y: int,width: int,ink: Color) -> void:
	draw_rect(Rect2(x,y,width,1),ink)


func _coin(x: int,y: int) -> void:
	draw_rect(Rect2(x-3,y-4,7,9),Color("#9f692e"))
	draw_rect(Rect2(x-4,y-3,9,6),Color("#c58b41"))
	draw_rect(Rect2(x-3,y-3,6,6),GOLD)
	_rule(x-2,y-4,5,Color("#fae2a4"))
	draw_rect(Rect2(x-1,y-2,2,4),Color("#936433"))


func _icon(index: int,x: int,y: int) -> void:
	match index:
		0:
			for i in 3:
				draw_rect(Rect2(x+i*3,y+5-i*2,9,12),INK)
				draw_rect(Rect2(x+i*3+1,y+6-i*2,7,10),[LINE,GOLD,JADE][i])
			draw_rect(Rect2(x+8,y+3,5,8),Color("#31514b"))
			draw_rect(Rect2(x+10,y+5,1,4),PAPER)
			_rule(x+9,y+7,3,PAPER)
		1:
			draw_rect(Rect2(x+2,y+2,11,12),Color("#854f2d"))
			draw_rect(Rect2(x+1,y+4,13,10),Color("#a7713b"))
			draw_rect(Rect2(x+3,y+9,9,4),WOOD)
			for v in [3,11]:
				draw_rect(Rect2(x+v,y+3,1,10),GOLD)
			_rule(x+2,y+2,11,GOLD)
			_rule(x+1,y+7,13,INK)
			draw_rect(Rect2(x+6,y+6,3,4),PAPER)
			_rule(x+7,y+8,1,WOOD)
		2:
			draw_rect(Rect2(x+5,y+1,6,6),PAPER)
			draw_rect(Rect2(x+4,y+1,8,2),GOLD)
			draw_rect(Rect2(x+2,y+6,12,7),Color("#7b4951"))
			draw_rect(Rect2(x+4,y+5,8,10),Color("#a94f51"))
			draw_rect(Rect2(x+3,y+6,4,4),ROSE)
			_rule(x+4,y+7,2,PAPER)
			_rule(x+6,y+13,5,ROSE)
		3:
			for i in 3:
				var tone := GOLD if _city.weapon_level>i else LINE
				draw_rect(Rect2(x+1+i*5,y+9-i*3,3,5+i*3),tone)
				_rule(x+1+i*5,y+9-i*3,3,PAPER)


func _draw() -> void:
	if not visible or not _portraits.has(district):
		return
	draw_rect(Rect2(0,0,480,270),INK)
	draw_texture(_portraits[district],Vector2.ZERO)
	for i in range(3):
		draw_rect(Rect2(190+2*i,0,2,270),[WOOD,LINE,Color("#29201e")][i])
	for y in [17,135,252]:
		draw_rect(Rect2(188,y-3,10,7),WOOD)
		_rule(188,y-3,10,LINE)
		draw_rect(Rect2(191,y-1,3,3),GOLD)
		_rule(191,y-1,3,PAPER)
	for i in 4:
		_rule(205,5+i,264,[WOOD,INK,LINE,INK][i])
	_text(207,31,TITLES[district],PAPER,18)
	_coin(420,24)
	_text(431,28,str(_city.field.coins),GOLD)
	_rule(205,39,264,WOOD)
	var left := 0
	for item in _city.field.items:
		if item.kind=="chest" and item.active:
			left += 1
	var guided := target_chest().is_finite()
	var status := [
		"보유 %d장" % _city.loot.owned.size(),
		"안내 중" if guided else "남은 %d개" % left,
		"체력 %d / %d" % [_city.player_hp,_city.PLAYER_MAX_HP],
		"피해 +%d" % _city.weapon_level
	]
	for i in SERVICES.size():
		var y := FIRST+i*ROW
		var current := i==selected
		if current:
			draw_rect(Rect2(204,y,265,ROW-1),Color("#44362b"))
			draw_rect(Rect2(204,y,2,ROW-1),GOLD)
		_rule(206,y+ROW-1,262,Color("#332d2d"))
		_text(212,y+21,str(i+1),GOLD if current else DULL)
		_icon(i,230,y+9)
		_text(256,y+21,SERVICES[i],PAPER)
		_text(346,y+21,status[i],DULL)
		var cost := _price(i)
		if i==0 or (i==1 and guided):
			_text(429,y+21,"무료",JADE)
		elif i==1 and left==0:
			_text(429,y+21,"완료",DULL)
		elif cost==0 or (i==2 and _city.player_hp==_city.PLAYER_MAX_HP):
			_text(429,y+21,"최대",DULL)
		else:
			_coin(432,y+17)
			_text(443,y+21,str(cost),GOLD if _city.field.coins>=cost else ROSE)
	var details := [
		["보유한 카드를 골라 손패를 바꿉니다.","전투 밖에서도 K로 덱을 편집할 수 있습니다."],
		["가까운 미개봉 보물함까지 길을 안내합니다.","보물함 개봉은 무료입니다." if not guided else "G 길 안내에서 언제든 다시 찾을 수 있습니다."],
		["잃어버린 체력을 1 회복합니다.","약병은 소모하지 않습니다."],
		["모든 카드의 기본 피해를 1 높입니다.","이번 여정에서 세 번까지 각인할 수 있습니다."]
	]
	_text(208,203,details[selected][0],GOLD)
	_text(208,224,_note if not _note.is_empty() else details[selected][1],PAPER if not _note.is_empty() else DULL)
	_rule(205,240,264,LINE)
	_text(206,258,"1~4 즉시    Enter 이용",PAPER)
	_text(343,258,"V 보상",JADE)
	_text(406,258,"Esc 나가기",DULL)
