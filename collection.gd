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
const Links = preload("res://cards/resonance.gd")
var _storage := false
var drafting := false
var detail := false
var comparing := false

func editing() -> bool:
	return visible and _storage and not drafting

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
	if not _city.can_collect() or not ((place=="street" and not _city.menu.visible) or (place=="shop" and _city.shop.visible) or (place=="gate" and _city.at_gate())):
		return
	_storage = true
	drafting = not _loot.drafts.is_empty()
	_open(-1)


func open_rewards() -> void:
	_storage = false
	drafting = false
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
	if drafting:
		_ids.append_array(_loot.drafts.front())
	elif _storage:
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
	detail = false
	comparing = false
	_note = ""
	_cursor = wrapi(index,0,_ids.size()) if not _ids.is_empty() else 0
	queue_redraw()


func _equip(id: int, slot: int) -> void:
	var card = _city.library.by_id(id)
	if _slot(id)==slot:
		_note = "이미 이 자리에 있어. 다른 번호로 바꿔 봐."
	elif _slot(id)>=0 and not _city.loadout.card_at(slot):
		_note = "장착한 두 카드의 자리를 바꿀 수 있어."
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
	if comparing:
		if key in [KEY_ESCAPE,KEY_Q]:
			comparing = false
		elif not drafting and key>=KEY_1 and key<=KEY_5:
			comparing = false
			_equip(_ids[_cursor],key-KEY_1)
		queue_redraw()
		return
	if detail:
		if key in [KEY_ESCAPE,KEY_TAB]:
			detail = false
			queue_redraw()
		return
	if _storage and key in [KEY_TAB,KEY_Q] and not _ids.is_empty():
		detail = key==KEY_TAB
		comparing = key==KEY_Q
		_confirm = false
		queue_redraw()
		return
	if drafting:
		if key in [KEY_RIGHT,KEY_DOWN,KEY_D,KEY_S,KEY_LEFT,KEY_UP,KEY_A,KEY_W]:
			_pick(_cursor+(-1 if key in [KEY_LEFT,KEY_UP,KEY_A,KEY_W] else 1))
		elif key in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:
			if not _confirm:
				_confirm = true
				queue_redraw()
			elif _loot.choose(_ids[_cursor]):
				var id: int = _ids[_cursor]
				drafting = false
				_browse(-1)
				_pick(_ids.find(id))
				_note = "카드 획득   ·   1~5로 자리를 골라 봐."
				_city.sound.cue("chest")
		elif key==KEY_ESCAPE and _confirm:
			_pick(_cursor)
		elif key in [KEY_ESCAPE,KEY_K]:
			drafting = false
			_browse(-1)
		return
	if _storage and key==KEY_F and not _loot.drafts.is_empty():
		drafting = true
		_browse(-1)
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
	if comparing:
		if not drafting and Rect2(21,79,438,130).has_point(p):
			handle(KEY_1+floori((p.y-79)/26))
		else:
			handle(KEY_Q)
	elif detail:
		handle(KEY_TAB)
	elif _storage and Rect2(340,11,120,26).has_point(p):
		handle(KEY_TAB if p.x>395 else KEY_Q)
	elif drafting:
		if Rect2(22,52,435,174).has_point(p):
			var picked := floori((p.x-22)/145)
			if _cursor!=picked:
				_pick(picked)
			else:
				handle(KEY_ENTER)
		elif p.y>231:
			handle(KEY_ESCAPE if p.x>345 else KEY_ENTER)
	elif Rect2(396,238,78,30).has_point(p):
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
	if comparing:
		_compare(_city.library.by_id(_ids[_cursor]))
		return
	if detail:
		_details(_city.library.by_id(_ids[_cursor]))
		return
	if drafting:
		_offer()
		return
	_txt(24,30,"덱 편집" if _storage else "카드 보상",PAPER,16)
	var heading := ("F  새 카드 선택   ·   " if not _loot.drafts.is_empty() else "")+"보유 %d장   ·   Q 비교   Tab 상세" % _loot.owned.size()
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
	_txt(195,253,"1~5 장착 · 교환" if _storage else "Enter   수령",PAPER)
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
		_txt(52,y+14,_short(card.title,111),PAPER if i==_cursor else DULL)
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
		var style := Links.style(card.battle)
		var pair := Links.partners(_city,card)
		var chain: String = Links.NAMES[style]+" · "+Links.NAMES[style^1]+"   ·   "+Links.BONUSES[style>>1]
		_txt(212,166,chain,Links.COLORS[style])
		var tip := "같은 계열 두 장을 4초 안에 사용" if not pair else pair+"번과 4초 안에 연계 가능"
		_txt(212,183,_note if _note else tip,METAL)


func _draw_slots() -> void:
	for i in 5:
		var x := 20+88*i
		var card = _city.loadout.card_at(i)
		var style := Links.style(card.battle) if card else 0
		var tone: Color = Links.COLORS[style] if card else DULL
		_box(x,193,86,38,INK)
		_box(x,193,86,1,tone if card else PATINA)
		_txt(x+5,208,"%d   %s" % [i+1,Links.NAMES[style] if card else "빈칸"],tone)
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


func _offer() -> void:
	_txt(24,30,"전리품   /   한 장 선택",PAPER,16)
	_txt(275,28,"남은 선택 %d회    Q 비교   Tab 상세" % _loot.drafts.size(),BRASS)
	_txt(25,50,"같은 계열의 서로 다른 두 장을 4초 안에 쓰면 연계가 발동해.",METAL)
	for i in 3:
		var card = _city.library.by_id(_ids[i])
		var style := Links.style(card.battle)
		var ink: Color = Links.COLORS[style]
		var x := 22+i*145
		_box(x,58,142,171,Color("#41352b") if _cursor==i else INK)
		if _cursor==i:
			draw_rect(Rect2(x,58,142,171),BRASS,false,1)
		draw_texture_rect(card.face_art,Rect2(x+49,65,44,72),false)
		_txt(x+71-floori(_width(card.title)*0.5),151,card.title,PAPER)
		_txt(x+8,169,_short("전투  "+card.battle[0],128),ink)
		_txt(x+8,185,_short("탐험  "+card.explore[0],128),DULL)
		_box(x+7,192,128,1,PATINA)
		var pair := Links.partners(_city,card)
		_txt(x+8,207,Links.NAMES[style]+("  ·  "+pair+"번 연계" if pair else "  ·  새 계열"),ink)
		_txt(x+8,222,Links.BONUSES[style>>1],PAPER)
	_txt(23,251,"Enter   이 카드를 받기" if _confirm else "좌우  비교     Enter  선택",BRASS)
	_txt(361,251,"Esc  취소" if _confirm else "Esc  나중에",DULL)


func _details(card: Resource) -> void:
	_txt(25,30,card.title+"   /   카드 상세",PAPER,16)
	_txt(370,28,"Tab  돌아가기",BRASS)
	for i in 2:
		var x := 21+i*221
		var plan: Array = card.battle if i==0 else card.explore
		_txt(x,57,("전투   " if i==0 else "탐험   ")+plan[0],BRASS)
		_box(x,65,211,1,PATINA)
		var y := 82
		for n in range(1,plan.size()):
			var line: String = _city.codex.Glossary.explain(plan[n],i==0)
			while _width(line)>209:
				var split := line.length()-1
				while _width(line.left(split))>209:
					split -= 1
				_txt(x,y,line.left(split),PAPER)
				y += 14
				line = line.substr(split)
			_txt(x,y,line,PAPER)
			y += 16
	var style := Links.style(card.battle)
	_txt(23,223,"연계   "+Links.NAMES[style]+" 또는 "+Links.NAMES[style^1]+" 카드를 4초 안에 이어 쓰면 "+Links.BONUSES[style>>1],METAL)
	_txt(23,251,"기본 피해 %d    ·    재사용 %.1f초    ·    %s" % [card.power,card.cooldown,Ranks.INFO[card.rank].label],BRASS)


func _short(text: String, limit: int) -> String:
	if _width(text)<=limit:
		return text
	while text and _width(text+"..")>limit:
		text = text.left(-1)
	return text+".."


func _pairs(hand: Array) -> int:
	var total := 0
	for i in hand.size():
		if hand[i]:
			for j in i:
				if hand[j] and Links.group(hand[i])==Links.group(hand[j]):
					total += 1
	return total


# Compute each hypothetical replacement on a copy. Draft comparisons must never
# grant a card or modify any cooldowns, even when a slot is already occupied.
func _compare(card: Resource) -> void:
	var hand := []
	var of_rank := 0
	for i in 5:
		var held = _city.loadout.card_at(i)
		hand.append(held)
		if held and held.rank==card.rank:
			of_rank += 1
	var before := _pairs(hand)
	var from := _slot(card.catalog_id)
	var info: Dictionary = Ranks.INFO[card.rank]
	_txt(24,30,"덱 비교   /   "+card.title,PAPER,16)
	_txt(363,28,"Q   돌아가기",BRASS)
	_txt(23,53,"기본 피해 %d   ·   재사용 %.1f초   ·   %s" % [card.power,card.cooldown,card.battle[0]],PAPER)
	_txt(23,73,"교체할 자리",BRASS)
	_txt(161,73,"현재 전투 효과",BRASS)
	_txt(293,73,"피해 변화",BRASS)
	_txt(380,73,"연계 쌍",BRASS)
	for i in 5:
		var y := 79+26*i
		var other = hand[i]
		var after := hand.duplicate()
		var blocked: bool = from<0 and of_rank>=info.carry_limit and (not other or card.rank!=other.rank)
		_box(21,y,438,24,INK if i%2==0 else Color("#191a1f"))
		_txt(26,y+16,str(i+1)+"    "+(_short(other.title,99) if other else "빈칸"),_tone(other.rank) if other else DULL)
		_txt(161,y+16,_short(other.battle[0],125) if other else "-",DULL)
		if blocked:
			_txt(293,y+16,info.label+" 한도 "+str(info.carry_limit)+"장",BRASS)
			continue
		if from>=0:
			_txt(293,y+16,"장착 중" if from==i else ("자리 교환" if other else "-"),METAL)
			continue
		after[i] = card
		var delta: int = card.power-(other.power if other else 0)
		var count := _pairs(after)
		_txt(293,y+16,"%+d" % delta,BRASS if delta<0 else METAL)
		_txt(380,y+16,"%d → %d" % [before,count],BRASS if count<before else METAL)
	_txt(23,226,"연계 쌍은 4초 안에 이어 쓸 수 있는 두 장의 조합 수야.",DULL)
	_txt(23,251,"Q  선택 화면으로 돌아가기" if drafting else "1~5  장착 또는 자리 교환     Esc  돌아가기",BRASS)
