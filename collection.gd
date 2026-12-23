extends Control

# The two ledgers share the same preview. Only storage can change the five slots.
const Ranks = preload("res://cards/card_ranks.gd")
const BRASS := Color("#ddb06f")
const PATINA := Color("#765739")
const PAPER := Color("#f2e5c8")
const DULL := Color("#baafa1")
const METAL := Color("#accdc5")
const INK := Color("#101116")
const CLOTH := Color("#212326")
const ROWS := 6

var _city: Node
var _loot: RefCounted
var _font: Font
var _storage := false
var _rank := -1
var _ids: Array = []
var _available: Array = []
var _cursor := 0
var _confirm := false
var _note := ""
var _mouse_mode := Input.MOUSE_MODE_VISIBLE


func setup(city: Node, font: Font) -> void:
	_city = city
	_loot = city.loot
	_font = font
	size = Vector2(480,270)
	z_index = 70
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_STOP
	hide()


func open_storage(place: String) -> void:
	if not ((place=="shop" and _city.shop.visible) or (place=="gate" and _city.at_gate())):
		return
	_storage = true
	_open(-1)


func open_rewards() -> void:
	_storage = false
	for rank in [2,3,4]:
		if not _loot.options(rank).is_empty():
			_open(rank)
			return
	_open(4)


func _open(rank: int) -> void:
	if not visible:
		_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_browse(rank)
	show()


func _slot(id: int) -> int:
	for i in 5:
		var card = _city.loadout.card_at(i)
		if card and card.catalog_id==id:
			return i
	return -1


func _browse(rank: int) -> void:
	_rank = rank
	_ids.clear()
	_available.clear()
	var others := []
	if _storage:
		# Newly acquired reserve cards first, then the cards already in hand.
		for i in range(_loot.owned.size()-1,-1,-1):
			var id: int = _loot.owned[i]
			if rank>=0 and _city.library.by_id(id).rank!=rank:
				continue
			if _slot(id)<0:
				_ids.append(id)
			else:
				others.append(id)
	else:
		_available = _loot.options(rank).duplicate()
		var chapter: int = _city.chapter
		if rank==2:
			# Preview the first three rescues before they become available.
			var first := 3*maxi(0,chapter-1)
			for i in 3:
				others.append_array(_loot.EPIC[first+i])
		elif rank==3:
			others.append_array(_loot.UNIQUE[chapter])
		else:
			others = range(321,331)
		for id in _available:
			others.erase(id)
		_ids.append_array(_available)
	_ids.append_array(others)
	_pick(0)


func _pick(index: int) -> void:
	_confirm = false
	_note = ""
	_cursor = wrapi(index,0,_ids.size()) if not _ids.is_empty() else 0
	queue_redraw()


func _equip(id: int, slot: int) -> void:
	var card = _city.library.by_id(id)
	if _slot(id)>=0:
		_note = "장착 중이다. 보관 중인 카드를 먼저 고르자."
	elif _loot.equip(id,slot):
		_note = "%s  ·  %d번 장착 완료" % [card.title, slot+1]
		_city.sound.cue("page")
	else:
		var info: Dictionary = Ranks.INFO[card.rank]
		_note = "%s 한도 %d장  ·  같은 등급과 교체 가능" % [info.label,info.carry_limit]
		_city.sound.cue("trap")
	queue_redraw()


func _claim(id: int) -> void:
	if id not in _available:
		return
	_note = ""
	if not _confirm:
		_confirm = true
	elif _loot.claim(id):
		var title: String = _city.library.by_id(id).title
		if _loot.awaiting_choice() or not _loot.options(4).is_empty():
			open_rewards()
		else:
			_browse(_rank)
			_pick(_ids.find(id))
		_note = "%s  ·  %s" % [title, "장착 완료" if _slot(id)>=0 else "보관함에 추가했다"]
		_city.sound.cue("page")
	else:
		_browse(_rank)
	queue_redraw()


func handle(key: Key) -> void:
	if not visible:
		return
	if key==KEY_ESCAPE and _confirm:
		_pick(_cursor)
	elif key==KEY_V and _storage:
		open_rewards()
	elif key==KEY_ESCAPE or (key==KEY_K and _storage) or (key==KEY_V and not _storage):
		hide()
		Input.mouse_mode = _mouse_mode
		_city.sound.cue("page")
	elif key in [KEY_W,KEY_UP,KEY_S,KEY_DOWN]:
		_pick(_cursor+(-1 if key in [KEY_W,KEY_UP] else 1))
	elif key in [KEY_PAGEUP,KEY_PAGEDOWN]:
		_pick(clampi(_cursor+(-ROWS if key==KEY_PAGEUP else ROWS),0,_ids.size()-1))
	elif key in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT,KEY_TAB]:
		var step := -1 if key in [KEY_A,KEY_LEFT] else 1
		_browse(wrapi(_rank+step,-1 if _storage else 2,5))
	elif not _ids.is_empty():
		if _storage and key>=KEY_1 and key<=KEY_5:
			_equip(_ids[_cursor],key-KEY_1)
		elif not _storage and key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			_claim(_ids[_cursor])


func _first() -> int:
	return maxi(0,mini(_cursor-2,_ids.size()-ROWS))


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed:
		return
	accept_event()
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		handle(KEY_UP if event.button_index==MOUSE_BUTTON_WHEEL_UP else KEY_DOWN)
		return
	if event.button_index!=MOUSE_BUTTON_LEFT:
		return
	var p: Vector2 = event.position
	if Rect2(396,238,78,30).has_point(p):
		handle(KEY_ESCAPE)
	elif Rect2(20,39,180,24).has_point(p):
		handle(KEY_LEFT if p.x<110 else KEY_RIGHT)
	elif Rect2(20,65,180,ROWS*20).has_point(p):
		var index := _first()+floori((p.y-65)/20)
		if index<_ids.size():
			_pick(index)
	elif _storage and Rect2(20,193,440,39).has_point(p) and not _ids.is_empty():
		_equip(_ids[_cursor],floori((p.x-20)/88))
	elif not _storage and (Rect2(20,211,440,26).has_point(p) or Rect2(185,238,90,30).has_point(p)):
		handle(KEY_ENTER)
	elif Rect2(320,238,75,30).has_point(p):
		handle(KEY_V)


func _txt(x: int, y: int, label: String, tone: Color, px:=11) -> void:
	draw_string(_font,Vector2(x,y),label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tone)


func _width(label: String, px:=11) -> int:
	return ceili(_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)


func _box(x: int, y: int, w: int, h: int, tone: Color) -> void:
	draw_rect(Rect2(x,y,w,h),tone)


func _tone(rank: int) -> Color:
	return Ranks.INFO[rank].color.lerp(PAPER,0.28) if rank>=0 else PAPER


func _draw() -> void:
	_box(0,0,480,270,Color(INK,0.96))
	_box(10,6,460,258,PATINA)
	_box(11,7,458,256,INK)
	_box(15,11,450,224,CLOTH)
	_box(15,11,450,26,Color("#352b24"))
	for x in [13,466]:
		for y in [9,260]:
			_box(x-1,y-1,3,3,PATINA)
			_box(x,y,1,1,PAPER)
	_txt(24,30,"여정 보관함" if _storage else "카드 보상",PAPER,16)
	var heading := "보유 %d장    ·    도감 %d / 330" % [_loot.owned.size(),_loot.seen.size()]
	if not _storage:
		var counts := []
		for i in [2,3,4]:
			counts.append("%s %d" % [Ranks.INFO[i].label,_loot.options(i).size()])
		heading = "선택 후보     "+"   ·   ".join(counts)
	_txt(452-_width(heading),28,heading,BRASS)
	_draw_list()
	if not _ids.is_empty():
		var card = _city.library.by_id(_ids[_cursor])
		_draw_card(card)
		if not _storage:
			_draw_condition(card)
	else:
		_txt(240,112,"이 등급의 카드는 아직 없다.",DULL)
	if _storage:
		_draw_slots()
	else:
		_draw_claim()
	_txt(22,253,"위아래  선택     좌우  등급",DULL)
	_txt(195,253,"1 ~ 5   장착" if _storage else "Enter   수령",PAPER)
	_txt(331,253,"V   보상" if _storage else "V   닫기",BRASS)
	_txt(399,253,"Esc  취소" if _confirm else "Esc  닫기",DULL)


func _draw_list() -> void:
	var title: String = Ranks.INFO[_rank].label if _rank>=0 else "전체"
	title += "    %d / %d" % [_cursor+1 if not _ids.is_empty() else 0,_ids.size()]
	_box(20,42,180,20,INK)
	_txt(27,56,"<",BRASS)
	_txt(110-floori(_width(title)*0.5),56,title,_tone(_rank))
	_txt(185,56,">",BRASS)
	var first := _first()
	for i in range(first,mini(first+ROWS,_ids.size())):
		var id: int = _ids[i]
		var card = _city.library.by_id(id)
		var y := 65+(i-first)*20
		var color := _tone(card.rank)
		if i==_cursor:
			_box(20,y,180,19,Color("#493929"))
			_box(20,y,3,19,BRASS)
		_txt(27,y+14,"%03d" % id,color)
		_txt(52,y+14,card.title,PAPER if i==_cursor else DULL)
		var status := "보관" if _slot(id)<0 else "%d번" % (_slot(id)+1)
		if not _storage:
			status = "수령" if id in _loot.owned else ("선택" if id in _available else "잠김")
		_txt(193-_width(status),y+14,status,METAL if id in _available else color)
	if _ids.size()>ROWS:
		_box(201,65,2,120,INK)
		_box(201,65+floori(120.0*first/_ids.size()),2,floori(120.0*ROWS/_ids.size()),PATINA)


func _draw_card(card: Resource) -> void:
	var color := _tone(card.rank)
	_box(211,44,70,112,INK)
	draw_texture_rect(card.face_art,Rect2(213,46,66,108),false)
	var info: Dictionary = Ranks.INFO[card.rank]
	_txt(292,58,"%s   ·   최대 %d장 장착" % [info.label,info.carry_limit],color)
	_txt(292,82,card.title,PAPER,16 if _width(card.title,16)<164 else 11)
	_box(292,91,160,1,PATINA)
	_txt(292,108,"전투",BRASS)
	_txt(326,108,card.battle[0],PAPER)
	_txt(292,127,"탐험",BRASS)
	_txt(326,127,card.explore[0],PAPER)
	_txt(292,149,"피해 %d    ·    재사용 %.1f초" % [card.power,card.cooldown],color)
	if _storage:
		_txt(212,178,_note if _note else "보관 중인 카드를 고른 뒤 1 ~ 5로 교체",METAL)


func _draw_slots() -> void:
	for i in 5:
		var x := 20+88*i
		var card = _city.loadout.card_at(i)
		var tone := _tone(card.rank) if card else DULL
		_box(x,193,86,38,INK)
		_box(x,193,86,1,tone if card else PATINA)
		_txt(x+5,208,"%d   %s" % [i+1,Ranks.INFO[card.rank].label if card else "빈칸"],tone)
		if card:
			var title: String = card.title
			if _width(title)>78:
				while _width(title+"..")>78:
					title = title.left(-1)
				title += ".."
			_txt(x+5,225,title,PAPER)


func _draw_condition(card: Resource) -> void:
	var id: int = card.catalog_id
	var chapter: int = _city.chapter
	var info: String
	if _rank==4:
		info = _loot.LEGEND[id-321]
		_txt(25,202,_loot.feats.progress(_city,id),BRASS)
	elif _rank==3:
		info = _loot.BOSSES[chapter]+" 처치 시 획득 가능. 2단계에서 피해를 받지 않고 이기면 확률이 20%p 오른다."
		var chance: int = _loot.UNIQUE_CHANCE[_loot.unique_misses]
		var status := "기본 확률  %d%%" % chance
		if _loot.unique_claimed or not _available.is_empty():
			status = "보스 보상 획득"
		elif _loot.boss_done:
			status = "미획득  ·  다음 보스 %d%%" % chance
		_txt(25,202,status,BRASS)
	else:
		var index: int = _loot.EPIC.find_custom(func(pair): return id in pair)
		info = "%d장  ·  %s 의뢰에서 직접 구하면 후보에 추가된다. 세 팀을 구하면 한 장 확정." % [2+floori(index/3.0),_loot.QUESTS[index]]
		var count: int = _loot.direct.size()
		_txt(25,202,"직접 구조 %d/3  ·  누적 %d%%" % [count,_loot.EPIC_CHANCE[count]],BRASS)
	var line := ""
	var y := 172
	for word in info.split(" "):
		var next := line+" "+word if line else word
		if _width(next)>247:
			_txt(211,y,line,DULL)
			y += 15
			line = word
		else:
			line = next
	_txt(211,y,line,DULL)


func _draw_claim() -> void:
	var picked: bool = [_loot.epic_claimed,_loot.unique_claimed,_loot.legend_id>0][_rank-2]
	var label := "조건을 달성하면 한 장을 고를 수 있다."
	if picked:
		label = "이번 여정의 레전더리를 이미 골랐다." if _rank==4 else "이 지역의 보상을 이미 골랐다."
	elif _confirm:
		label = "이번 여정에서 단 한 장만 고를 수 있다.   Enter  확정" if _rank==4 else "이 지역에서 한 장만 고를 수 있다.   Enter  확정"
	elif _ids[_cursor] in _available:
		label = "Enter  수령   ·   Esc  나중에 선택"
	if _note:
		label = _note
	_box(20,212,440,20,Color("#513426") if _confirm else INK)
	_txt(240-floori(_width(label)*0.5),226,label,BRASS if _confirm else METAL)
