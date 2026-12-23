extends Control

const Front = preload("res://shop_exterior.gd")
const Interior = preload("res://shop_interior.gd")
const Ranks = preload("res://cards/card_ranks.gd")
const TITLES := ["황동 모루", "잿물강 교역소", "달맞이 약방"]
const LOTS := [Vector2i(9,23),Vector2i(18,20),Vector2i(35,24)]
const NORMALS := [Vector2.RIGHT,Vector2.DOWN,Vector2.UP]
const PRICES := [3,5,8,12]
const UPGRADES := [4,7,10]
const PAPER := Color("#eadcc2")
const GOLD := Color("#e4b36c")
const DULL := Color("#b1a390")
const WOOD := Color("#533e32")
const INK := Color("#14151b")
const LINE := Color("#806041")
const FIRST := 44
const ROW := 25

var locations: Array[Vector2] = [Vector2(10.36,23.5),Vector2(18.5,21.32),Vector2(35.5,23.68)]
var exterior := Front.new()
var stock: Array = []
var sold: Array = []
var district := 0
var selected := 0
var replacing := false
var _slot := 0
var _city: Node
var _font: Font
var _note := ""
var _portraits := {}
var _cursor := Input.MOUSE_MODE_VISIBLE


func setup(city: Node, font: Font) -> void:
	stock.clear()
	sold.clear()
	_city = city
	_font = font
	size = Vector2(480,270)
	z_index = 22
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	if not _city.field.sites.is_empty():
		_city.field.sites["shop"] = locations.duplicate()
	var excluded := []
	for i in 5:
		var owned = _city.loadout.card_at(i)
		if owned:
			excluded.append(owned.catalog_id)
	for i in TITLES.size():
		var ids := []
		for rank in range(1,5):
			var card = _city.library.draw_rank(rank,excluded)
			ids.append(card.catalog_id)
			excluded.append(card.catalog_id)
		stock.append(ids)
		sold.append([false,false,false,false])


func build_exterior(parent: Node, material: ShaderMaterial) -> void:
	parent.add_child(exterior)
	exterior.build(_city,material,LOTS,NORMALS)
	for i in LOTS.size():
		parent.buildings.trades[LOTS[i]] = TITLES[i]


func nearby() -> int:
	if _city.hall.inside or _city.in_combat or _city.won or _city.player_hp<=0 or not _city.field.pending.is_empty():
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
	replacing = false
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
	replacing = false
	hide()
	Input.mouse_mode = _cursor
	_city.sound.cue("page")


func snapshot() -> Dictionary:
	return {"stock":stock.duplicate(true),"sold":sold.duplicate(true)}


func restore(data: Dictionary) -> void:
	close()
	if data.has("stock") and data.stock.size()==TITLES.size():
		stock = data.stock.duplicate(true)
		sold = data.sold.duplicate(true)
	else:
		for row in sold:
			row.fill(false)


func _price(item: int) -> int:
	if item<4:
		return PRICES[item]
	if item==4:
		return 1
	if _city.weapon_level>=UPGRADES.size():
		return 0
	return UPGRADES[_city.weapon_level]


func _pick(index: int) -> void:
	if replacing:
		_slot = index
	else:
		selected = index
	_note = ""
	queue_redraw()


func handle_key(key: Key) -> void:
	if not visible:
		return
	if key==KEY_ESCAPE and replacing:
		replacing = false
		_note = ""
		queue_redraw()
		return
	if key==KEY_ESCAPE or key==KEY_F:
		close()
		return
	var limit := 5 if replacing else 6
	if key in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
		var step := -1 if key in [KEY_UP,KEY_W] else 1
		_pick(wrapi((_slot if replacing else selected)+step,0,limit))
		return
	if key>=KEY_1 and key<KEY_1+limit:
		_pick(key-KEY_1)
	elif key not in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		return
	_buy()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	if not click and not event is InputEventMouseMotion:
		return
	var point: Vector2 = event.position
	var count := 5 if replacing else 6
	if Rect2(205,FIRST,264,count*ROW).has_point(point):
		var row := int((point.y-FIRST)/ROW)
		if row!=(_slot if replacing else selected):
			_pick(row)
		if click:
			_buy()
	elif click and Rect2(385,240,95,30).has_point(point):
		handle_key(KEY_ESCAPE)
	elif click and Rect2(202,240,180,30).has_point(point):
		_buy()
	if click:
		accept_event()


func _buy() -> void:
	queue_redraw()
	var cost := _price(selected)
	if selected<4 and sold[district][selected]:
		_note = "이미 팔린 카드입니다."
		return
	if selected==5 and cost==0:
		_note = "각인이 최고 단계에 도달했습니다."
		return
	if selected==4 and _city.player_hp>=_city.PLAYER_MAX_HP:
		_note = "체력이 이미 가득 찼습니다."
		return
	if _city.field.coins<cost:
		_note = "동전 %d개가 더 필요합니다." % (cost-_city.field.coins)
		return
	if selected<4:
		var card = _city.library.by_id(stock[district][selected])
		if not replacing:
			_slot = -1
			var same := 0
			for n in 5:
				var owned = _city.loadout.card_at(n)
				if owned and owned.rank==card.rank:
					same += 1
				if owned==null and _slot==-1:
					_slot = n
			if _slot<0 or same>=Ranks.INFO[card.rank].carry_limit:
				_slot = _city.selected_slot
				replacing = true
				_note = ""
				return
		if not _city.loadout.equip(_slot,card):
			_note = "등급 한도 초과 · 같은 등급을 고르세요."
			return
		sold[district][selected] = true
		replacing = false
		_city.cooldowns[_slot] = 0.0
		_city.selected_slot = _slot
		_city.card_arm.queue_redraw()
		_note = "%d번에 %s 장착" % [_slot+1,card.title]
	elif selected==4:
		_city.player_hp += 1
		_note = "체력 회복    %d / %d" % [_city.player_hp,_city.PLAYER_MAX_HP]
	else:
		_city.weapon_level += 1
		_note = "모든 카드의 기본 피해가 1 늘었습니다."
	_city.field.coins -= cost
	_city.sound.cue("heal" if selected==4 else "coin")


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
	_text(207,31,"교체할 카드" if replacing else TITLES[district],PAPER,18)
	_coin(420,24)
	_text(431,28,str(_city.field.coins),GOLD)
	_rule(205,39,264,WOOD)
	var count := 5 if replacing else 6
	for i in count:
		var y := FIRST+i*ROW
		var current := i==(_slot if replacing else selected)
		if current:
			draw_rect(Rect2(204,y,265,ROW-1),Color("#44362b"))
			draw_rect(Rect2(204,y,2,ROW-1),GOLD)
		_rule(206,y+ROW-1,262,Color("#332d2d"))
		_text(211,y+16,str(i+1),GOLD if current else DULL)
		var card = null
		if replacing:
			card = _city.loadout.card_at(i)
		elif i<4:
			card = _city.library.by_id(stock[district][i])
		var tone := PAPER if current else DULL
		if card:
			var hue: Color = Ranks.INFO[card.rank].color.lerp(PAPER,0.3)
			draw_texture_rect(card.face_art,Rect2(229,y+2,12,20),false)
			_text(245,y+16,card.title,tone)
			_text(365,y+16,Ranks.INFO[card.rank].label,hue)
		elif replacing:
			_text(247,y+16,"빈 슬롯",DULL)
		else:
			if i==4:
				draw_rect(Rect2(230,y+10,10,4),Color("#bd6561"))
				draw_rect(Rect2(233,y+7,4,10),Color("#bd6561"))
				_text(247,y+16,"약초 치료",tone)
				_text(362,y+16,"%d / %d" % [_city.player_hp,_city.PLAYER_MAX_HP],DULL)
			else:
				for j in 3:
					var mark := GOLD if _city.weapon_level>j else WOOD
					draw_rect(Rect2(229+j*5,y+12-j*2,3,5+j*2),mark)
				_text(247,y+16,"전투 각인",tone)
				_text(362,y+16,"%d / 3" % _city.weapon_level,DULL)
		if not replacing:
			if i<4 and sold[district][i]:
				_text(430,y+16,"품절",DULL)
			elif i==5 and _price(i)==0:
				_text(430,y+16,"최대",DULL)
			else:
				_coin(430,y+12)
				_text(441,y+16,str(_price(i)),GOLD if _city.field.coins>=_price(i) else Color("#df9082"))
	if replacing:
		var offer = _city.library.by_id(stock[district][selected])
		_text(208,190,"구매   %s    ·    동전 %d" % [offer.title,_price(selected)],GOLD)
		_text(208,211,"선택한 기존 카드는 사라집니다.",PAPER)
	elif selected<4:
		var focus = _city.library.by_id(stock[district][selected])
		_text(208,211,"전투   %s   ·   피해 %d" % [focus.battle[0],focus.power+_city.weapon_level],GOLD)
	else:
		_text(208,211,"잃어버린 체력을 1 회복합니다." if selected==4 else "모든 카드의 기본 피해를 1 높입니다.",GOLD)
	if not _note.is_empty():
		_text(208,230,_note,PAPER)
	elif replacing:
		_text(208,230,"1 ~ 5    교체할 슬롯을 선택하세요.",DULL)
	elif selected<4:
		var focus = _city.library.by_id(stock[district][selected])
		_text(208,230,"탐험   "+focus.explore[0],DULL)
	_rule(205,240,264,LINE)
	_text(206,258,"1 ~ 5 교체    Enter 확정" if replacing else "1~6 구매    상하 선택    Enter 확정",PAPER)
	_text(410,258,"Esc 취소" if replacing else "Esc 나가기",DULL)
