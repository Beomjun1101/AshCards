extends Control

# Keep the street visible behind the letterpress title. Scenes use a 480x270 HUD.
const INK := Color("#101116")
const EARTH := Color("#31271e")
const PAPER := Color("#f0dfbf")
const BRASS := Color("#d6a760")
const PATINA := Color("#866640")
const DULL := Color("#bab1a2")
const LOW := Color("#848484")
const METAL := Color("#a8c3bc")
const LEGEND := [
	["WASD  /  Shift","이동과 질주"],
	["마우스  /  Q · E","시점 돌리기"],
	["좌클릭  /  J","기본 공격 · 누르고 있으면 연사"],
	["우클릭  /  1 ~ 5","선택 카드 또는 슬롯별 카드 사용"],
	["휠  /  Tab","카드 선택과 전투 대상 변경"],
	["Space","이동 방향으로 회피 · 가만히 있으면 뒤로"],
	["F  /  C","상점과 보물함 이용 · 카드 도감"],
	["Esc  /  M  /  B","일시 정지 · 전체 소리 · 배경음악"]
]

var city: Node
var font: Font
var clock := 0.0
var mode := ""
var actions: Array = []
var choice := 0
var help := false
var previous := ""
var data := {}
var ash: Array[Vector3] = []


func setup(world: Node, face: Font) -> void:
	city = world
	font = face
	size = Vector2(480,270)
	z_index = 60
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7157
	for i in 62:
		ash.append(Vector3(rng.randf_range(0,480), rng.randf_range(0,270), rng.randf_range(0.33,1.1)))


func open(page: String) -> void:
	mode = page
	help = false
	choice = 0
	actions.clear()
	match page:
		"title":
			if not data.is_empty():
				actions.append(["이어하기","load"])
			actions.append(["새 여정","begin"])
			actions.append(["조작법","help"])
		"pause":
			actions = [["계속하기","resume"],["조작법","help"],["새 여정","restart"]]
		"death":
			actions = [["다시 도전","retry"],["새 여정","restart"]]
		"victory":
			actions = [["새 여정","new"],["조작법","help"]]
		"confirm":
			actions = [["돌아가기","back"],["새 여정 시작","new"]]
	show()
	city.status.get_parent().hide()
	city.field.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	queue_redraw()


func _resume() -> void:
	hide()
	city.status.get_parent().show()
	city.field.show()
	city.render_player = city.player
	city.render_angle = city.angle
	city._update_screen()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _select() -> void:
	if help:
		help = false
		queue_redraw()
		return
	var action: String = actions[choice][1]
	city.sound.cue("page")
	match action:
		"help": help = true
		"back": open(previous)
		"resume": _resume()
		"retry":
			city._restore_checkpoint()
			_resume()
		"load":
			city.checkpoint = data
			city.field.explored = data.explored.duplicate()
			city._restore_checkpoint(false)
			_resume()
		"restart","begin":
			if action=="begin" and data.is_empty():
				city._start_new()
				_resume()
			else:
				previous = mode
				open("confirm")
		"new":
			city._start_new()
			_resume()
	queue_redraw()


func handle(key: Key) -> void:
	if help:
		if key in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE,KEY_BACKSPACE]:
			help = false
			queue_redraw()
		return
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or (mode=="death" and key==KEY_R):
		_select()
	elif key==KEY_ESCAPE or key==KEY_P:
		if mode=="pause":
			_resume()
		elif mode=="confirm":
			open(previous)
	elif key in [KEY_W,KEY_UP,KEY_DOWN,KEY_S]:
		choice = wrapi(choice + (-1 if key in [KEY_W,KEY_UP] else 1),0,actions.size())
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	if not click and not event is InputEventMouseMotion:
		return
	if help:
		if click:
			help = false
		return
	for i in actions.size():
		if Rect2(30,143+i*26,174,24).has_point(event.position):
			choice = i
			if click:
				accept_event()
				_select()
			return


func _process(delta: float) -> void:
	if not visible:
		return
	clock += delta
	if mode=="title" or (mode=="confirm" and previous=="title"):
		city.field.elapsed = clock
		city.street.update_view(Vector2(23.62,22.67),1.17+sin(clock*0.24)*0.035,74,3.0,0.19)
	queue_redraw()


func _txt(x: int, y: int, text: String, tone: Color, px:=11) -> void:
	draw_string(font,Vector2(x+1,y+1),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,INK)
	draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tone)


func _bar(x: int,y: int,w: int,h: int,tone: Color) -> void:
	draw_rect(Rect2(x,y,w,h),tone)


func _stamp(x: int,y: int,ink: Color) -> void:
	for d in range(-3,4):
		var h := 3-absi(d)
		_bar(x+d,y-h,1,1+2*h,ink)
	_bar(x-1,y-1,3,3,INK)
	_bar(x,y,1,1,PAPER)


func _draw() -> void:
	if not visible:
		return
	_bar(0,0,480,270,Color(INK,0.23))
	for i in 100:
		_bar(4*i,0,4,270,Color(INK,0.95*(1.0-smoothstep(0.06,0.95,i/100.0))))
	for i in 23:
		var fade := Color(INK,0.68*pow(1.0-i/23.0,2))
		_bar(0,i*3,480,3,fade)
		_bar(0,267-i*3,480,3,fade)
	for p in ash:
		var x := roundi(fposmod(p.x-clock*5.0*p.z+sin(clock+p.y)*2.0,480))
		var y := roundi(fposmod(p.y+clock*8.0*p.z,270))
		_bar(x,y,1,1,Color(BRASS,0.25+0.27*p.z))
	if help:
		_help_page()
		return
	var caption := "A  S  H  C  A  R  D  S"
	_stamp(38,41,BRASS)
	_bar(46,41,15,1,PATINA)
	_txt(68,45,caption,BRASS)
	_bar(204,41,18,1,PATINA)
	_stamp(230,41,BRASS)
	var title: String = {"title":"잿빛 도시","pause":"잠시 멈춤","confirm":"새 여정","death":"쓰러졌다","victory":"북문 너머"}[mode]
	_txt(32,89,title,PAPER,36)
	match mode:
		"title":
			if not data.is_empty():
				var goal: String = "북문 탈출" if data.roster.max()==0 else city.Combat.WAVES[data.wave][1]
				_txt(34,117,"기록   %02d   %s" % [data.wave+1,goal],METAL)
			else:
				_txt(34,117,"안개를 뚫고 북문에 닿아라.",DULL)
		"pause":
			_txt(34,116,"%02d    %s" % [city.fight.wave+1,city.fight.title],METAL)
			_txt(34,132,"전투 각인 +%d    동전 %d" % [city.weapon_level,city.field.coins],BRASS)
		"confirm":
			_txt(34,115,"이전 기록이 새 여정으로 바뀝니다.",DULL)
		"victory","death":
			_txt(34,111,"처치 %d    완벽 회피 %d    전리금 %d" % [city.fight.kills,city.fight.perfects,city.fight.earned],BRASS)
			var ending := "마지막 기록에서 다시 도전할 수 있다."
			if mode=="victory":
				ending = "새벽 안개 속으로 마지막 피난선이 떠났다." if city.field.bells==3 else "물안개 너머 누군가 종을 기다린다."
			_txt(34,130,ending,DULL)
	for i in actions.size():
		var y := 143+i*26
		if choice==i:
			_bar(30,y,174,23,EARTH)
			_bar(30,y,174,1,PATINA)
			_bar(30,y+22,174,1,PATINA)
			_stamp(42,y+11,BRASS)
			_txt(163,y+16,"Enter",BRASS)
		_txt(55,y+16,actions[i][0],PAPER if choice==i else DULL)
	_bar(34,234,32,1,PATINA)
	_txt(34,252,"M   전체 소리 "+("꺼짐" if city.sound.muted else "켜짐"),DULL)
	_txt(155,252,"B   배경음악 "+("꺼짐" if city.sound.music_muted else "켜짐"),DULL)
	_txt(346,252,"위아래 선택   ·   Enter",DULL)


func _help_page() -> void:
	_bar(38,14,404,242,INK)
	_bar(39,15,402,240,PATINA)
	_bar(40,16,400,238,Color("#1d1d22"))
	_txt(60,43,"거리에서 살아남기",PAPER,17)
	_txt(357,42,"Esc   돌아가기",BRASS)
	_bar(60,53,360,1,PATINA)
	for i in LEGEND.size():
		var y := 72+i*19
		_txt(60,y,LEGEND[i][0],BRASS)
		_txt(184,y,LEGEND[i][1],PAPER)
	_bar(60,214,360,1,PATINA)
	_txt(60,236,"공격 직전에 피하면 다음 일격에 피해가 2 더해진다.",METAL)
