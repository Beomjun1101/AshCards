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
	["F  /  C  /  V","상점과 보물함 이용 · 도감 · 카드 보상"],
	["Esc  /  M  /  B","일시 정지 · 전체 소리 · 배경음악"],
	["G  /  H  /  I","길 안내 · 약병 사용 · 장비 강화"],
	["K  /  T","덱 편집과 승리 보상 · 길잡이 켜기 / 끄기"]
]

var city: Node
var font: Font
const PRICE := [4,10,18]
const GEAR := ["속사 장갑","사슬 갑옷","바람 장화"]
var result := ""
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
		"oath":
			actions = [["시련에 도전한다","trial"],["그대로 떠난다","forward"]]
		"gear":
			result = ""
			for title in GEAR:
				actions.append([title,"upgrade"])
		"guide":
			actions = [["주요 목표","track"],["뱃사공의 종","track"],["가까운 상점","track"]]
			if city.hall.inside:
				actions.clear()
				for key in ["A","B","V","S"]:
					actions.append([city.hall.name_of(key),"fixture",key])
				choice = ["A","B","V","S"].find(city.hall.aim)
			else:
				if not city.in_trial or city.cleared():
					actions.append([city.hall.TITLES[city.chapter],"track"])
				if city.shop.target_chest().is_finite():
					actions.append(["보물함","chest"])
				choice = actions.size()-1 if city.tracking==4 else city.tracking
		"passage":
			for i in 2:
				actions.append([city.Campaign.GIFTS[city.chapter*2+i][0],"take"])
		"rescue":
			actions = [["직접 구한다","rescue"],["호위대를 고용한다","rescue"],["쉬고 지나간다","rescue"]]
		"pause":
			actions = [["계속하기","resume"],["조작법","help"],["새 여정","restart"]]
		"death":
			actions = [["다시 도전","retry"],["새 여정","restart"]]
		"victory":
			actions = [["새 여정","restart"],["조작법","help"]]
		"confirm":
			actions = [["돌아가기","back"],["새 여정 시작","new"]]
	if page in ["death","pause"] and city.in_trial and not city.cleared():
		actions.insert(1,["시련 포기","retire"])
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
	if not OS.has_feature("web"):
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
		"upgrade":
			_upgrade()
		"fixture":
			city.hall.choose(city,actions[choice][2])
			_resume()
		"track","chest":
			city.track(4 if action=="chest" else choice)
			_resume()
		"trial":
			city.accept_trial()
			_resume()
		"forward":
			open("victory" if city.chapter==5 else "passage")
		"retire":
			city.leave_trial()
			open("victory" if city.chapter==5 else "passage")
		"take":
			if city.loot.awaiting_choice():
				city.collection.open_rewards()
				return
			city._cross_gate(choice)
			_resume()
		"rescue":
			if city.rescue_choice(choice):
				_resume()
		"retry":
			city._restore_checkpoint()
			_resume()
		"load":
			city.checkpoint = data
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
	if city.at_gate():
		if key==KEY_K:
			city.collection.open_storage("gate")
			return
		if key==KEY_V:
			city.collection.open_rewards()
			return
		if key==KEY_ESCAPE:
			city.won = false
			city.left_gate = true
			_resume()
			return
	if (mode=="guide" and key in [KEY_G,KEY_ESCAPE]) or (mode=="gear" and key in [KEY_I,KEY_ESCAPE]):
		_resume()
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
		if _button(i).has_point(event.position):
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
	if mode=="gear":
		_gear_page()
		return
	if mode=="guide":
		_guide_page()
		return
	if mode in ["passage","rescue","oath"]:
		_choice_page()
		return
	var caption := "A  S  H  C  A  R  D  S"
	_stamp(38,41,BRASS)
	_bar(46,41,15,1,PATINA)
	_txt(68,45,caption,BRASS)
	_bar(204,41,18,1,PATINA)
	_stamp(230,41,BRASS)
	var title: String = {"title":"잿빛 도시","pause":"잠시 멈춤","confirm":"새 여정","death":"쓰러졌다","victory":"첫 새벽"}[mode]
	_txt(32,89,title,PAPER,36)
	match mode:
		"title":
			if not data.is_empty():
				_txt(34,116,"%d장   %s    %s" % [data.chapter+1,city.Campaign.DISTRICTS[data.chapter],city.Campaign.clock(data.play_time)],METAL)
				var goal: String = city.Campaign.GATES[data.chapter] if data.roster.max()==0 else "전투 %02d" % (data.wave+1)
				_txt(34,132,goal+"   ·   구조 %d / 15" % data.rescued,DULL)
			else:
				_txt(34,117,"북문을 넘어, 도시의 새벽을 되찾아라.",DULL)
		"pause":
			_journal()
			_txt(34,116,"%02d    %s" % [city.fight.wave+1,city.fight.title],METAL)
			_txt(34,132,"전투 각인 +%d    동전 %d" % [city.weapon_level,city.field.coins],BRASS)
		"confirm":
			_txt(34,115,"이전 기록이 새 여정으로 바뀝니다.",DULL)
		"victory","death":
			_txt(34,111,"처치 %d  완벽 회피 %d  수입 %d" % [city.fight.kills,city.fight.perfects,city.fight.earned],BRASS)
			var ending := "마지막 기록에서 다시 도전할 수 있다."
			if mode=="victory":
				ending = _ending()
				_journal()
			_txt(34,130,ending,DULL)
	for i in actions.size():
		var y := int(_button(i).position.y)
		if choice==i:
			_bar(30,y,174,23,EARTH)
			_bar(30,y,174,1,PATINA)
			_bar(30,y+22,174,1,PATINA)
			_stamp(42,y+11,BRASS)
			_txt(163,y+16,"Enter",BRASS)
		_txt(55,y+16,actions[i][0],PAPER if choice==i else DULL)
	if actions.size()>3:
		return
	_bar(34,234,32,1,PATINA)
	if mode=="victory":
		_gate_keys(34,252)
		return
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
		var y := 68+i*15
		_txt(60,y,LEGEND[i][0],BRASS)
		_txt(184,y,LEGEND[i][1],PAPER)
	_bar(60,214,360,1,PATINA)
	_txt(60,236,"공격 직전에 피하면 다음 일격에 피해가 2 더해진다.",METAL)


func _ending() -> String:
	if city.seals==5 and city.rescued==15:
		return "다섯 인장이 부서지자 안개가 걷혔다."
	if city.rescued==15 and city.bells_rung+city.field.bells>=12:
		return "열다섯 척이 새벽을 건넜다. 모두 돌아왔다."
	if city.rescued>=10:
		return "피난선의 불빛이 강을 가득 메웠다."
	if city.rescued>=5:
		return "성문이 열리자 몇 척의 배가 돌아왔다."
	return "해가 떴다. 강에는 빈 배만 떠 있다."


func _journal() -> void:
	_bar(262,31,193,200,Color(INK,0.93))
	_bar(262,31,193,1,PATINA)
	_bar(262,230,193,1,PATINA)
	_txt(275,53,"%d장   %s" % [city.chapter+1,city.Campaign.DISTRICTS[city.chapter]],PAPER,15)
	_txt(275,72,"여정   "+city.Campaign.clock(city.play_time)+"    전투   "+city.Campaign.clock(city.battle_time),DULL)
	_txt(275,89,"구조 %d / 15     종 %d / 18" % [city.rescued,city.bells_rung+city.field.bells],METAL)
	_bar(275,100,166,1,PATINA)
	for i in 6:
		var y := 117+i*19
		var done: bool = i<city.chapter or (i==city.chapter and city.won)
		var color := BRASS if done else (PAPER if i==city.chapter else LOW)
		_stamp(280,y-4,color)
		_txt(291,y,city.Campaign.DISTRICTS[i],color)
		if i<city.gifts.size():
			_txt(374,y,city.Campaign.GIFTS[city.gifts[i]][0],METAL)
		elif i==city.chapter:
			_txt(385,y,"완료" if done else "진행 중",color)


func _button(i: int) -> Rect2:
	if mode=="gear":
		return Rect2(42,76+i*41,396,37)
	if mode=="guide":
		return Rect2(40,98+i*(26 if actions.size()==5 else 28),196,24)
	if mode in ["passage","rescue","oath"]:
		return Rect2(40,117+i*36,400,32)
	return Rect2(30,143+i*26,174,24)


func _gate_keys(x: int, y: int) -> void:
	var reward := "V  카드 보상"
	if city.loot.awaiting_choice():
		reward = "V  미수령 카드 선택"
	elif not city.loot.options(4).is_empty():
		reward = "V  레전더리 선택"
	_txt(x,y,"K  덱 편집     "+reward+"     Esc  거리로",BRASS)


func _choice_page() -> void:
	var chapter: int = city.chapter
	var passage := mode=="passage"
	var account: String
	var heading: String
	var legend: String
	var hints: Array = []
	if mode=="oath":
		heading = city.Campaign.TRIALS[chapter]
		account = "세 종에 응답한 망령들이 돌아왔다. 공명하는 카드로 물리쳐라."
		legend = "종의 시련     /     새벽의 인장 %d / 5" % city.seals
		hints = ["7연전 · 매 전투 자동 저장 · 공명 피해 +4", "시련을 건너뛰고 여정을 계속한다."]
	elif passage:
		heading = city.Campaign.DISTRICTS[chapter+1]
		account = city.Campaign.ACCOUNT[chapter]
		legend = "제 %d 장     /     유물 하나를 골라 다음 지역으로" % (chapter+2)
		for i in 2:
			hints.append(city.Campaign.GIFTS[chapter*2+i][1])
	else:
		var site: int = city.encounters[city.fight.wave][3]
		var story: Array = city.Campaign.STORIES[chapter][int(site/3)-1]
		heading = story[0]
		account = story[1]
		legend = "구조 요청     /     동전 %d     ·     지금까지 %d팀 구조" % [city.field.coins,city.rescued]
		hints = ["추격대 격퇴 · 체력 회복 · 에픽 후보 2장 추가",
			"동전 %d개를 내고 전투 없이 구한다." % city.Campaign.SUPPLIES,
			"구조를 포기하고 체력을 모두 회복한다."]
	_bar(20,12,440,246,Color(INK,0.95))
	_bar(21,13,438,1,PATINA)
	_bar(21,256,438,1,PATINA)
	_stamp(46,33,BRASS)
	_txt(60,37,legend,BRASS)
	_txt(40,70,heading,PAPER,25)
	_txt(41,94,account,DULL)
	for i in actions.size():
		var box := _button(i)
		var y := int(box.position.y)
		var picked := choice==i
		var available: bool = mode!="rescue" or i!=1 or city.field.coins>=city.Campaign.SUPPLIES
		draw_rect(box,EARTH if picked else Color("#1b1c21"))
		if picked:
			draw_rect(box,PATINA,false,1)
			_stamp(52,y+15,BRASS)
		_txt(63,y+20,actions[i][0],(PAPER if picked else DULL) if available else LOW)
		_txt(174,y+20,hints[i],(METAL if picked else DULL) if available else LOW)
	if passage or mode=="oath":
		_bar(40,198,400,1,PATINA)
		var warning: String = city.loot.feats.warning(city)
		var tip: String = city.Campaign.TASKS[chapter+1] if passage else "완주하면 인장을 얻고 약병을 채운다."
		_txt(41,217,warning if warning else tip,METAL)
		_gate_keys(41,243)
		_txt(367,243,"Enter  결정",DULL)
		return
	var prompt := "위아래 선택    ·    Enter 결정"
	if mode=="rescue" and choice==1 and city.field.coins<city.Campaign.SUPPLIES:
		prompt = "동전이 부족합니다"
	_txt(41,243,"여정  "+city.Campaign.clock(city.play_time),BRASS)
	_txt(436-ceili(font.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x),243,prompt,DULL)


func _guide_page() -> void:
	_bar(20,15,440,240,Color(INK,0.95))
	_bar(21,16,438,1,PATINA)
	_bar(21,253,438,1,PATINA)
	_journal()
	_txt(40,49,"길잡이",PAPER,22)
	var summary := [ "북문을 지키는 종지기를 쓰러뜨려라.","피난선을 묶은 쇠사슬을 풀어라.","등대의 렌즈를 되찾아라.","가시덩굴의 근원을 찾아라.","성채의 용광로를 멈춰라.","재의 섭정을 몰아내라." ]
	_txt(40,70,"카드로 공명 후 F로 적을 기절시켜라." if city.hall.inside else summary[city.chapter],METAL)
	_txt(40,90,"목적지를 고르면 바닥에 길이 표시된다.",DULL)
	for i in actions.size():
		var box := _button(i)
		var y := int(box.position.y)
		var picked := i==choice
		draw_rect(box,EARTH if picked else Color("#1b1c21"))
		if picked:
			draw_rect(box,PATINA,false,1)
			_stamp(51,y+13,BRASS)
		_txt(63,y+18,actions[i][0],PAPER if picked else DULL)
		var goal: String = city.Campaign.GATES[city.chapter] if city.cleared() else "전투 %d" % (city.fight.wave+1)
		var flags: int = city.vaults[city.chapter]
		var status: String = [goal,"%d / 3" % city.field.bells,"동전 %d" % city.field.coins,"완료" if flags==7 else "별철 +2","안내 중"][i]
		if actions[i][1]=="chest":
			status = "안내 중"
		if city.hall.inside:
			status = "출구" if i==3 else ("완료" if flags & (1<<i) else ("잠김" if i==2 and flags!=3 else "미완료"))
		_txt(226-ceili(font.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x),y+18,status,BRASS)
	if actions.size()<5:
		_txt(40,224,"F 조사   ·   I 장비   ·   H 약병" if city.hall.inside else "2장부터 종 3개  ·  출구에서 시련",METAL)
	_txt(40,244,"G  닫기     위아래 선택     Enter  안내",BRASS)
	_txt(272,244,"새벽의 인장   %d / 5" % city.seals,BRASS)

const PORTRAITS := [
	["...x.x....","..p#p#px..",".xp#p#p#x.",".###+###+.","..######p.",".p+#p#px..",".x+xx+x...","..+++++...","..p##px...","..xxxxx..."],
	[".pp....pp.","px#pxxp#xp","x###pp###x","x+p####p+x","..#p##p#..","..p#pp#p..","..#p##p#..","..x++++x..","..p#pp#p..","...xppx..."],
	["....pp++p.","....p###x.","....x++px.","....p###x.","....x##px.","...p###px.","..p##xp##.","pp##px##x.","x++++++px.","xxxx..xxx."]
]


func _upgrade() -> void:
	var rank: int = city.gear[choice]
	if rank>=3:
		result = "마지막 단계까지 강화했다."
	elif city.ore<rank+1 or city.field.coins<PRICE[rank]:
		result = "별철이나 동전이 부족하다."
	else:
		city.ore -= rank+1
		city.field.coins -= PRICE[rank]
		city.gear[choice] += 1
		if choice==1:
			city.player_hp += 1
		city._save_checkpoint()
		city.sound.variant("steel",-4,1.05+rank*0.12)
		result = "%s +%d   ·   강화해 장착했다." % [GEAR[choice],rank+1]
		return
	city.sound.cue("trap")


func _icon(slot: int, top: int) -> void:
	var metal: Color = [DULL,METAL,BRASS,PAPER][city.gear[slot]]
	for row in 10:
		for x in 10:
			var ink: String = PORTRAITS[slot][row][x]
			if ink!=".":
				_bar(54+x*2,top+8+row*2,2,2,{"p":metal,"#":metal.darkened(0.32),"x":metal.darkened(0.6),"+":BRASS}[ink])


func _gear_page() -> void:
	_bar(25,15,430,239,Color(INK,0.97))
	_bar(26,16,428,1,PATINA)
	_bar(26,252,428,1,PATINA)
	_txt(42,46,"장비 강화",PAPER,21)
	_txt(257,43,"별철  %d      동전  %d" % [city.ore,city.field.coins],BRASS)
	_txt(42,65,"금고에서 별철 두 개, 지역 보스에게서 한 개를 얻는다.",METAL)
	for i in 3:
		var r: int = city.gear[i]
		var box := _button(i)
		var y := int(box.position.y)
		draw_rect(box,EARTH if choice==i else Color("#1b1c21"))
		if choice==i:
			draw_rect(box,PATINA,false,1)
		_icon(i,y)
		_txt(85,y+16,GEAR[i]+"  +"+str(r),PAPER)
		for n in 3:
			_bar(85+n*20,y+24,17,3,BRASS if r>n else PATINA.darkened(0.46))
		var next := mini(3,r+1)
		var value: String = ["공격 간격  %.3f초" % (0.52-0.045*next),
			"최대 체력  %d" % (city.PLAYER_MAX_HP-r+next),
			"회피 대기  %.2f초" % (city.fight.dodge_duration()+(r-next)*0.1)][i]
		_txt(176,y+15,"다음 단계" if r<3 else "최대 단계",DULL)
		_txt(176,y+30,value,METAL)
		if r<3:
			var rich: bool = city.ore>r and city.field.coins>=PRICE[r]
			_txt(324,y+22,"별철 %d   동전 %d" % [r+1,PRICE[r]],BRASS if rich else DULL)
		else:
			_txt(353,y+22,"완성",BRASS)
	_txt(42,216,result if result else "강화한 장비는 이번 여정이 끝날 때까지 유지된다.",METAL)
	_txt(42,239,"I  닫기        위아래  선택        Enter  강화",BRASS)
