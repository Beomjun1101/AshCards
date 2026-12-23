extends Control

signal practice(id: int)

const FX = preload("res://cards/spell_fx.gd")
const Ranks = preload("res://cards/card_ranks.gd")
const Glossary = preload("res://cards/glossary.gd")
const CHAPTERS := [1, 201, 276, 306, 321]
const COUNT := 330
const PAPER := Color("#e0d6bd")
const BRASS := Color("#c4a16c")
const PATINA := Color("#6a5540")
const INK := Color("#131415")
const GUTTER := Color("#0e0e0f")

var _library: RefCounted
var _loot: RefCounted
var _font: Font
var _card: Resource
var _id := 1
var _details := false
var preview := false
var elapsed := 0.0
var battle := true


func setup(library: RefCounted, font: Font, loot: RefCounted) -> void:
	_library = library
	_loot = loot
	_font = font
	size = Vector2(480, 270)
	z_index = 20
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hide()


func open_at(id: int) -> void:
	if not visible:
		_details = false
		preview = false
	elapsed = 0.0
	_id = wrapi(id, 1, COUNT + 1)
	_card = _library.by_id(_id)
	if _card.explore.size()==1:
		battle = true
	show()
	queue_redraw()


func handle_key(key: Key) -> void:
	if not visible:
		return
	if key >= KEY_1 and key <= KEY_5:
		open_at(CHAPTERS[key - KEY_1])
		return
	match key:
		KEY_LEFT:
			open_at(_id - 1)
		KEY_RIGHT:
			open_at(_id + 1)
		KEY_PAGEUP:
			open_at(_id - 10)
		KEY_PAGEDOWN:
			open_at(_id + 10)
		KEY_SPACE:
			preview = not preview
			elapsed = 0.0
			queue_redraw()
		KEY_TAB:
			if preview:
				if _card.explore.size()>1:
					battle = not battle
				elapsed = 0.0
			else:
				_details = not _details
			queue_redraw()
		KEY_T:
			practice.emit(_id)


func _text(x: int, baseline: int, value: String, ink: Color, px := 11) -> void:
	draw_string(_font, Vector2(x, baseline), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


func _rule(x: int, y: int, width: int, ink: Color) -> void:
	draw_rect(Rect2(x, y, width, 1), ink)


func _stud(x: int, y: int, color: Color) -> void:
	draw_rect(Rect2(x-1, y-1, 3, 3), GUTTER)
	_rule(x-1, y, 3, color)
	draw_rect(Rect2(x, y-1, 1, 3), color)
	_rule(x, y-1, 1, PAPER)


func _draw() -> void:
	if _card == null:
		return
	var rank: int = _card.rank
	var tone: Color = Ranks.INFO[rank].color.lerp(PAPER, 0.34)
	draw_rect(Rect2(0, 0, 480, 270), Color(0.04, 0.05, 0.06, 0.91))
	# Cloth cover, metal corner caps and recessed vertical book hinge.
	draw_rect(Rect2(16, 14, 448, 225), GUTTER)
	draw_rect(Rect2(14, 10, 452, 225), Color("#372f27"))
	draw_rect(Rect2(17, 13, 446, 219), INK)
	draw_rect(Rect2(22, 18, 148, 209), Color("#242323"))
	draw_rect(Rect2(175, 18, 283, 209), Color("#232629"))
	for x in [166, 170, 176]:
		draw_rect(Rect2(x, 18, 1, 209), PATINA if x == 170 else GUTTER)
	for y in [38, 119, 199]:
		draw_rect(Rect2(162, y, 18, 5), GUTTER)
		_rule(163, y+1, 16, PATINA)
		_rule(166, y+2, 9, BRASS)
	for x in [20, 460]:
		for y in [16, 228]:
			var dx := 1 if x == 20 else -1
			var dy := 1 if y == 16 else -1
			for i in 8:
				_rule(x if dx > 0 else x-7+i, y+i*dy, 8-i, PATINA)
			_stud(x+2*dx, y+2*dy, BRASS)

	_text(41, 39, "카드 도감", BRASS)
	_text(104, 39, "%03d" % _id, PAPER)
	_text(125, 39, "/ 330", Color("#aba696"))
	_text(25, 255, "좌우  한 장씩      PgUp / PgDn  열 장씩      1 ~ 5  등급", Color("#beb9ac"))
	_text(375, 255, "C / Esc  닫기", PAPER)
	if preview:
		_preview(tone)
		return
	if _details:
		_draw_details(tone)
		return
	draw_rect(Rect2(52, 53, 91, 147), GUTTER)
	draw_texture_rect(_card.face_art, Rect2(49, 50, 88, 144), false)
	var status := "발견" if _id in _loot.seen else "미발견"
	var history := "%s   ·   %d / 330" % [status, _loot.seen.size()]
	_text(93 - floori(_width(history)*0.5), 208, history, PAPER)
	_text(48, 223, "Tab   효과 상세", BRASS)
	# The chapter tabs double as numeric shortcuts.
	var x := 191
	for chapter in CHAPTERS.size():
		var title := "%d %s" % [chapter + 1, Ranks.INFO[chapter].label]
		_text(x, 40, title, tone if rank == chapter else Color("#a3a19b"))
		var w := ceili(_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x)
		if rank == chapter:
			_rule(x, 45, w, tone)
		x += w + 10
	var title_px := 22 if _font.get_string_size(_card.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x < 253 else 16
	_text(192, 79, _card.title, PAPER, title_px)
	_rule(192, 90, 249, PATINA)
	_stud(192, 90, tone)
	_stud(441, 90, tone)
	_text(192, 111, "탐험", BRASS)
	_text(240, 111, _card.explore[0], PAPER)
	_text(192, 133, "전투", BRASS)
	_text(240, 133, _card.battle[0], PAPER)
	_rule(192, 147, 249, Color("#464139"))
	_text(192, 166, "피해량  %d" % _card.power, tone)
	_text(278, 166, "재사용  %.1f초" % _card.cooldown, tone)
	_text(374, 166, "한도  %d장" % Ranks.INFO[rank].carry_limit, tone)
	_text(192, 186, "획득", BRASS)
	_text(231, 186, _source(), PAPER)
	draw_rect(Rect2(192, 196, 249, 23), Color("#38322b"))
	_rule(192, 196, 249, PATINA)
	_rule(192, 218, 249, PATINA)
	_text(210,211,"Space   이펙트 미리보기      T   연습",PAPER)


func _source() -> String:
	match _card.rank:
		0:
			return "일반 적  ·  커먼까지 최대 %d명" % (50 - _loot.common_misses)
		1:
			var pool: int = _loot.RARE.find_custom(func(ids): return _id in ids)
			var district: String = _loot.REGIONS[pool] if pool<6 else "전 지역"
			return "%s · 레어까지 %d상자 이내" % [district, 1 if _loot.first_chest else 6 - _loot.rare_misses]
		2:
			var index: int = _loot.EPIC.find_custom(func(ids): return _id in ids)
			return "%d장  %s 구조" % [2 + floori(index/3.0), _loot.QUESTS[index]]
		3:
			var index: int = _loot.UNIQUE.find_custom(func(ids): return _id in ids)
			return "%d장  %s 처치" % [index+1, _loot.BOSSES[index]]
	return "업적  ·  V 보상에서 조건 확인"


func _width(value: String) -> int:
	return ceili(_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x)


# Each action starts its own line. Keep a wrapped continuation unnumbered.
func _lines(plan: Array, combat: bool) -> Array:
	if plan.size() == 1:
		return [["", "전투 중에만 사용할 수 있다"]]
	var lines := []
	for i in range(1, plan.size()):
		var prefix := str(i)
		var line := ""
		for word in Glossary.explain(plan[i], combat).split(" "):
			var next := line + " " + word if line else word
			if _width(next) > 238:
				lines.append([prefix, line])
				prefix = ""
				line = word
			else:
				line = next
		lines.append([prefix, line])
	return lines


func _draw_details(tone: Color) -> void:
	draw_rect(Rect2(63, 52, 68, 110), GUTTER)
	draw_texture_rect(_card.face_art, Rect2(60, 49, 66, 108), false)
	_text(93 - floori(_width(_card.title) * 0.5), 176, _card.title, PAPER)
	_text(48, 196, "T   이 카드 연습", tone)
	_text(48, 216, "Tab   요약 보기", BRASS)
	var explore := _lines(_card.explore, false)
	var battle := _lines(_card.battle, true)
	var rows := explore.size() + battle.size()
	var step := mini(19, floori(180.0 / (rows + 1)))
	var gap := mini(26, 182 - step * (rows + 1))
	var top := 35 + floori((182 - gap - step * (rows + 1)) * 0.5)
	var second := top + step * (explore.size() + 1) + gap
	_draw_plan(top, step, "탐험", _card.explore[0], explore, BRASS)
	_rule(190, second - 13 - floori(gap * 0.5), 254, PATINA)
	_draw_plan(second, step, "전투", _card.battle[0], battle, tone)
	_text(380, second, "기본 피해 %d" % _card.power, tone)


func _draw_plan(y: int, step: int, mode: String, label: String, lines: Array, tone: Color) -> void:
	_text(190, y, mode, tone)
	_text(226, y, label, PAPER)
	for row in lines:
		y += step
		_text(191, y, row[0], tone)
		_text(206, y, row[1], Color("#ccc8bb"))


func _process(delta: float) -> void:
	if visible and preview:
		elapsed = fmod(elapsed+delta,1.85)
		queue_redraw()


func _preview(tone: Color) -> void:
	draw_texture_rect(_card.face_art,Rect2(49,50,88,144),false)
	_text(36,217,"Space  설명으로",BRASS)
	var plan: Array = _card.battle if battle else _card.explore
	_text(191,42,_card.title,PAPER,16)
	_text(191,62,("전투   " if battle else "탐험   ")+plan[0],tone)
	draw_rect(Rect2(186,72,260,120),GUTTER)
	var target := Vector2(316,135)
	var delay := 0.29 if battle and not plan.has("instant") else 0.0
	var duration: float = (0.63+0.085*_card.rank) if battle else (0.74+0.09*_card.rank)
	if elapsed<delay:
		var t := elapsed/delay
		FX.flight(self,_card,Vector2(396,157).lerp(target,t),t,0.93)
	else:
		FX.play(self,_card,battle,target,1.05,(elapsed-delay)/duration)
	_text(191,214,"Tab   전투 / 탐험 전환" if _card.explore.size()>1 else "전투 전용",BRASS)
	_text(384,214,"T   연습",PAPER)
