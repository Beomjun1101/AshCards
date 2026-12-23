extends Control

# The 3D street renders at 320x180. All HUD marks snap to the finer 480x270 grid.
const INK := Color("#16151a")
const SMOKE := Color("#171618d6")
const GOLD := Color("#caa165")
const BROWN := Color("#775332")
const PAPER := Color("#f1dfb6")
const JADE := Color("#9ad7c9")
const RUST := Color("#a63d2c")
const CORAL := Color("#ed7950")
const ICE := Color("#9dc9e4")
const AIM := Vector2(240,128)
const HEAD := [0.615,0.687,0.81,0.62,0.66,0.68]
const DAMAGE_LIFE := 0.62

var city: Node
var font: Font
var _last: Array[Dictionary] = []
var _damage: Array[Dictionary] = []
var _blocked: Array[Rect2] = []
var _ticks := 0.0


func setup(game: Node, face: Font) -> void:
	city = game
	font = face
	size = Vector2(480,270)
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if city == null:
		return
	if city.won or city.player_hp <= 0 or city.collection.visible or city.codex.visible or city.shop.visible or city.menu.visible:
		visible = false
		if city.won or city.player_hp <= 0:
			_damage.clear()
			_last.clear()
		return
	_ticks += delta
	var fight = city.fight
	for i in range(_damage.size()-1,-1,-1):
		_damage[i].age += delta
		if _damage[i].age > DAMAGE_LIFE:
			_damage.remove_at(i)
	# Anchor a hit number to the impact point even if that mob immediately dies.
	for i in fight.members.size():
		var m: Dictionary = fight.members[i]
		if i >= _last.size():
			_last.append({})
		var old := _last[i]
		if m.flash > 0.0 and m.damage > 0 and (m.flash > old.get("flash",0.0) or m.hp < old.get("hp",0)):
			_damage.append({"at":m.pos, "amount":m.damage, "age":0.0, "side":1 if i%2==0 else -1})
		old.flash = m.flash
		old.hp = m.hp
	if _last.size() > fight.members.size():
		_last.resize(fight.members.size())
	visible = city.in_combat or fight.hurt>0.0 or not fight.orbs.is_empty() or not _damage.is_empty()
	if visible:
		queue_redraw()


func _rect(x: float, y: float, w: float, h: float, tone: Color) -> void:
	if w>0 and h>0:
		draw_rect(Rect2(x,y,w,h),tone)


func _width(value: String) -> int:
	return ceili(font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x)


func _label(x: float, y: float, text: String, tone: Color, centered := false) -> void:
	var at := Vector2(x-floorf(_width(text)*0.5) if centered else x,y).round()
	draw_string(font,at+Vector2.DOWN,text,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color(INK,tone.a))
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,11,tone)


func _heart(x: int, y: int, full: bool) -> void:
	var edge := Color("#ef9770") if full else Color("#725c52")
	var base := Color("#7e2020") if full else Color("#352a2b")
	var fill := Color("#ca3e32") if full else Color("#302729")
	for dx in [0,6]:
		_rect(x+dx+1,y,4,1,INK)
		_rect(x+dx,y+1,6,4,INK)
		_rect(x+dx+1,y+1,4,3,edge)
		_rect(x+dx+1,y+2,4,3,fill)
	_rect(x,y+3,12,3,INK)
	_rect(x+1,y+3,10,2,fill)
	for i in 5:
		_rect(x+i+1,y+i+6,10-i*2,1,INK)
		_rect(x+i+1,y+i+5,10-i*2,1,base)
		if i<3:
			_rect(x+i+1,y+i+5,8-i*2,1,fill)
	if full:
		_rect(x+2,y+2,2,1,PAPER)
		_rect(x+1,y+3,1,1,edge)


func _vitals() -> void:
	var count: int = city.PLAYER_MAX_HP
	for i in count:
		_heart(11+i*(12 if count>8 else 14),11,i<city.player_hp)
	_rect(12,28,8,9,INK)
	_rect(11,29,10,7,INK)
	_rect(13,29,6,7,BROWN)
	_rect(12,30,8,4,GOLD)
	_rect(13,29,6,1,PAPER)
	_rect(15,30,2,4,BROWN)
	_rect(17,30,1,4,PAPER)
	_label(25,36,str(city.field.coins),PAPER)
	if city.fight.blessed_slot>=0:
		_label(12,67,"공명  %d번  +4" % (city.fight.blessed_slot+1),GOLD)
	if city.flasks>0:
		_label(54,36,"H  약병 %d" % city.flasks,JADE)
	if city.shield_time>0.0:
		_label(12,51,"보호",ICE)


func _banner() -> void:
	var fight = city.fight
	var alive := 0
	for member in fight.members:
		if member.hp>0:
			alive += 1
	var title: String = fight.title + fight.arts.phase_label()
	var left := 240 - ceili((_width(title)+48)/2.0)
	var span := 480-left*2
	_rect(left,7,span,18,SMOKE)
	_rect(left+3,6,span-6,1,BROWN)
	_rect(left+3,25,span-6,1,BROWN)
	for x in [left,480-left]:
		_rect(x-1,13,3,6,GOLD)
		_rect(x-2,15,5,2,PAPER)
	_label(left+10,20,title,PAPER)
	_rect(480-left-31,11,1,10,BROWN)
	_label(480-left-24,20,"%d명"%alive,GOLD)
	var hint := "좌클릭 공격   우클릭 카드"
	if alive>1:
		hint += "   Tab 대상"
	if fight.chanting:
		_label(240,40,"부활 차단   ·   %s에게 피해 %d" % ["섭정" if city.chapter==5 else "종지기",fight.break_left],JADE,true)
	elif not fight.arts.hint().is_empty():
		_label(240,40,fight.arts.hint(),PAPER,true)
	elif fight.counter>0.0:
		_label(240,40,"반격 +2   %.1f초" % fight.counter,JADE,true)
	else:
		_label(240,40,city.Campaign.RULES.get(fight.rule,hint),Color("#d7c8af"),true)


func _dodge() -> void:
	var fight = city.fight
	var ready: bool = fight.dodge_cd<=0.0
	var tone := JADE if ready or fight.iframe>0.0 else GOLD
	var label := "회피" if ready else "%.1f초" % (ceilf(fight.dodge_cd*10.0)/10.0)
	_label(391,20,"Space",PAPER)
	_label(467-_width(label),20,label,tone)
	_rect(390,24,78,5,INK)
	_rect(391,25,76,3,BROWN.darkened(0.5))
	_rect(391,25,roundf(76.0*clampf(1.0-fight.dodge_cd/fight.dodge_duration(),0.0,1.0)),2,tone)
	# Two chevrons point away from the attacker during the invulnerable step.
	if fight.iframe>0.0:
		for dir in [-1,1]:
			var x: float = AIM.x + dir*(11+roundf(15.0*fight.iframe/0.32))
			for i in 4:
				_rect(x-dir*i,AIM.y-i,2,1,JADE)
				_rect(x-dir*i,AIM.y+i,2,1,JADE)


func _reticle() -> void:
	_rect(AIM.x-1,AIM.y-1,3,3,INK)
	_rect(AIM.x,AIM.y,1,1,PAPER)
	var cooldown := clampf(city.fight.attack_cd/0.52,0.0,1.0)
	var color := JADE if city.fight.counter>0.0 else GOLD.lerp(BROWN,cooldown)
	for v in [Vector2.UP,Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN]:
		var p: Vector2 = AIM+v*(5+roundf(cooldown*3.0))
		var end: Vector2 = p+v*2
		draw_line(p,end,INK,2)
		draw_line(p,end,color,1)


func _screen(at: Vector2, h: float) -> Vector2:
	var cam: Camera3D = city.street.camera
	var xyz := Vector3(at.x,h,at.y)
	if cam.to_local(xyz).z >= -0.04:
		return Vector2.INF
	return (cam.unproject_position(xyz)*1.5).round()


# Reserve space for the selected opponent first. Stack crowded bars without
# replacing the target name or painting over the minimap.
func _place_bar(at: Vector2, span: int, height: int) -> Vector2:
	var x := clampf(at.x,span*0.5+3,477-span*0.5)
	var y := clampf(at.y,45+height,179)
	if y-height<97 and x+span*0.5>=399:
		x = 396-span*0.5
	var box := Rect2(x-span*0.5,y-height,span,height+12)
	for i in 8:
		var hit := false
		for prior in _blocked:
			if box.intersects(prior):
				hit = true
				box.position.y = prior.position.y-box.size.y-2
				if box.position.y<97 and box.end.x>=399:
					x = 396-span*0.5
					box.position.x = x-span*0.5
				break
		if not hit or box.position.y<43:
			break
	if box.position.y<43:
		return Vector2.INF
	_blocked.append(box)
	return Vector2(x,box.position.y+height).round()


func _mark_enemy(index: int, selected: bool, sides: Array) -> void:
	var m: Dictionary = city.fight.members[index]
	var at: Vector2 = m.render_pos
	if m.hp<=0 or not city._has_path(city.render_player,at):
		return
	var readying: bool = m.windup>0.0 and m.stun<=0.0
	var progress := 1.0-clampf(m.windup/maxf(m.windup_max,0.001),0.0,1.0)
	var pin := _screen(at,m.get("crest",HEAD[m.kind]))
	var covered := pin.x>382 and pin.y<102
	if not pin.is_finite() or pin.x<12 or pin.x>468 or covered:
		if readying or selected:
			var local: Vector3 = city.street.camera.to_local(Vector3(at.x,0.5,at.y))
			var side := 0 if local.x<0 else 1
			_edge(side,sides[side],progress if readying else -1.0,local.z>0.0)
			sides[side] += 1
		return
	var width := 48 if selected else 28
	var label: String = m.name if selected else ""
	if m.mirror:
		label = "거울 갑옷"
	elif city.fight.rule=="banner" and index==0:
		label = "기수"
	if m.stun>0.0:
		label = "기절"
	elif readying:
		label = "조준" if m.kind==4 else ("주문" if m.ranged else "공격")
		label = m.get("tell",label)
		if m.kind==2 and city.fight.chanting:
			label = "망자 소환"
		if not m.ranged and m.windup<=0.24 and city.fight.dodge_cd<=0.0:
			label = "회피!"
	var span := maxi(width+10,_width(label)+6)
	var pos := _place_bar(pin-Vector2(0,7),span,18 if label else 5)
	if not pos.is_finite():
		if readying:
			var side := 0 if pin.x<AIM.x else 1
			_edge(side,sides[side],progress,false)
			sides[side] += 1
		return
	var x := pos.x-width*0.5
	var y := pos.y
	var tint := ICE if m.stun>0.0 else CORAL
	if m.undead:
		tint = JADE
	if m.flash>0.0:
		tint = PAPER
	_rect(x-2,y-1,width+4,6,INK)
	_rect(x,y,width,4,Color("#47272a"))
	var fill := ceili(width*float(m.hp)/maxi(m.max_hp,1))
	_rect(x,y,fill,3,RUST)
	_rect(x,y,fill,2,tint)
	if label:
		var label_color := CORAL.lightened(0.45) if readying else (ICE if m.stun>0.0 else PAPER)
		_label(pos.x,y-4,label,JADE if label=="회피!" else label_color,true)
	if readying:
		_fuse(x,y+5,width,progress)
	if selected:
		for dx in [-1,1]:
			var end: float = pos.x + dx*(width*0.5+3)
			_rect(end-1,y,3,4,GOLD)
			_rect(end,y-1,1,6,PAPER)
		for i in 3:
			_rect(pos.x-2+i,y+(10 if readying else 6)+i,5-i*2,1,PAPER)


func _fuse(x: float, y: float, span: int, progress: float) -> void:
	_rect(x-1,y-1,span+2,5,INK)
	var fill := roundf(progress*span*0.5)
	var hue := Color("#ffb142") if progress<0.70 else Color("#ffe3a2")
	_rect(x,y,fill,3,hue)
	_rect(x+span-fill,y,fill,3,hue)


func _edge(side: int, row: int, progress: float, rear: bool) -> void:
	var signum := 1 if side==0 else -1
	var tip := 6 if side==0 else 474
	var y := 147 + row*15
	var tone := CORAL if progress>=0.0 else GOLD
	for i in 6:
		_rect(tip+signum*i-1,y-i-1,3,3,INK)
		_rect(tip+signum*i-1,y+i-1,3,3,INK)
	for i in 6:
		_rect(tip+signum*i,y-i,2,1,tone)
		_rect(tip+signum*i,y+i,2,1,tone)
	if progress>=0.0:
		_label(tip+signum*21,y+2,"뒤!" if rear else "!",PAPER,true)
		_fuse(tip+10 if side==0 else tip-32,y+5,22,progress)


func _arrow(pos: Vector2, dir: Vector2) -> void:
	# Project the full shaft so a sidestep changes its apparent length.
	var head := _screen(pos,0.414)
	if not head.is_finite() or not Rect2(-30,-30,540,330).has_point(head):
		return
	var tail := _screen(pos-dir*0.33,0.457)
	if not tail.is_finite():
		return
	var d: float = city.render_player.distance_to(pos)
	var r := clampf(roundf(city.street.focal*0.019/maxf(0.1,d)),2,11)
	var along := (head-tail).normalized()
	var side := along.orthogonal()
	draw_line(tail,head,INK,r*0.7+2)
	draw_line(tail,head,GOLD,maxf(1,r*0.5))
	for signum in [-1,1]:
		draw_line(tail+along*4,tail+side*signum*r-along*3,CORAL,2)
	for i in range(-int(r),int(r)+1):
		var w := r-absf(i)
		_rect(head.x-w-1,head.y+i,2*w+3,1,INK)
		_rect(head.x-w,head.y+i,2*w+1,1,PAPER if i<0 else ICE)


func _conjure(corpse: Vector2) -> void:
	var boss: Dictionary = city.fight.members[0]
	var t := clampf(1.0-boss.windup/boss.windup_max,0.0,1.0)
	var from: Vector2 = boss.render_pos
	var radius := 0.22+sin(t*PI)*0.13
	# A broken seal on the paving and a spiral reaching from the caster's hands.
	for i in 48:
		var a := i*TAU/48.0+_ticks*0.78
		var point := corpse+Vector2.from_angle(a)*radius
		var p := _screen(point,0.028)
		if not p.is_finite():
			continue
		if i%8==0:
			var tip := _screen(point,0.18+sin(_ticks*6.0+i)*0.04)
			if tip.is_finite():
				draw_line(p,tip,Color(JADE,0.55),1.0)
				_rect(tip.x-1,tip.y-1,3,3,PAPER)
		elif i%8!=1:
			_rect(p.x,p.y,2,1,JADE)
	if not city._has_path(city.render_player,from):
		return
	for i in 45:
		var u := fposmod(i*0.02222+_ticks*0.55,1.0)
		if u>t*2.7:
			continue
		var phase := _ticks*8.0+u*TAU*2
		var at := from.lerp(corpse,u)+Vector2.from_angle(phase)*(0.09+0.08*u)
		var height := lerpf(0.58,0.10,u)+0.28*sin(PI*u)+0.045*cos(phase)
		var pin := _screen(at,height)
		if pin.is_finite() and Rect2(0,0,480,270).has_point(pin):
			_rect(pin.x-2,pin.y-2,5,5,Color(JADE,0.25))
			_rect(pin.x,pin.y,2,2,PAPER if i%5==0 else JADE)


func _souls() -> void:
	for m in city.fight.members:
		var rising: bool = m.hp<=0 and city.fight.chanting
		if not rising and not (m.hp>0 and m.undead):
			continue
		var at: Vector2 = m.render_pos
		if not city._has_path(city.render_player,at):
			continue
		if rising:
			_conjure(at)
		for j in (22 if rising else 9):
			var phase := j*2.4+_ticks*3.0
			var age := fposmod(_ticks*0.84+j*0.177,1.0)
			var pin := _screen(at+Vector2.from_angle(phase)*(0.16+age*0.05),0.02+age*0.63)
			if pin.is_finite():
				_rect(pin.x-1,pin.y,3,5,Color(JADE,(1-age)*0.4))
				_rect(pin.x,pin.y,1,3,Color(JADE,1-age))


func _orb(orb: Dictionary) -> void:
	var pos: Vector2 = orb.pos
	if not city._has_path(city.render_player,pos):
		return
	if orb.arrow:
		_arrow(pos,orb.direction)
		return
	var p := _screen(pos,0.417)
	if not p.is_finite() or not Rect2(-50,-50,580,370).has_point(p):
		return
	var d: float = city.render_player.distance_to(pos)
	var r := clampi(roundi(city.street.focal*0.054/maxf(0.1,d)),3,18)
	var dir: Vector2 = orb.direction
	var species: int = orb.get("species",0)
	var glow := Color("#47deb34a")
	var rim := Color("#1a8c81")
	var core := Color("#71f7d3")
	var fleck := Color("#bbfff4")
	if species==2:
		glow = Color("#79caff4a")
		rim = Color("#525fc8")
		core = Color("#80dfff")
		fleck = Color("#e7f7ff")
	elif species==4:
		glow = Color("#fc8c374a")
		rim = Color("#b53f26")
		core = Color("#ffb240")
		fleck = Color("#ffdb8a")
	for i in range(6,0,-1):
		var tail := _screen(pos-dir*i*0.046,0.417+sin(i*0.6+_ticks*9)*0.012)
		if not tail.is_finite():
			continue
		var size_px := maxi(2,r-i)
		_rect(tail.x-size_px,tail.y-size_px,size_px*2,size_px*2,glow)
	for i in range(-r,r+1):
		var w := roundf(sqrt(r*r-i*i))
		_rect(p.x-w-2,p.y+i,2*w+5,1,glow)
		_rect(p.x-w,p.y+i,2*w+1,1,rim)
		var inner := floorf(w*0.68)
		_rect(p.x-inner,p.y+roundf(i*0.64),2*inner+1,1,core)
	for i in 7:
		var phase := _ticks*3.5+i*TAU/7.0
		var ember := p + (Vector2.from_angle(phase)*(r+3+2*sin(phase*4))).round()
		_rect(ember.x,ember.y,2,2,fleck)
	_rect(p.x-r,p.y-1,2*r+1,2,PAPER)
	_rect(p.x-1,p.y-r,2,2*r+1,PAPER)


func _draw() -> void:
	if city == null or not visible:
		return
	var fight = city.fight
	fight.arts.draw(self)
	for trap in fight.hazards:
		var color: Color = {"brimstone":CORAL,"tide":ICE,"briar":JADE}[fight.rule]
		var progress: float = 1.0-trap.left/trap.delay
		fight.arts._ring(self,trap.at,trap.radius,color,progress,0.0)
		# If the circle falls below the player's view, leave a warning on the reticle.
		if city.player.distance_to(trap.at)<trap.radius:
			_label(AIM.x,160,"발밑 주의",color,true)
			_fuse(AIM.x-27,164,54,progress)
	if fight.ritual_used:
		_souls()
	for orb in fight.orbs:
		_orb(orb)
	if fight.hurt>0.0:
		var k := clampf(fight.hurt/0.36,0.0,1.0)
		for i in 12:
			draw_rect(Rect2(2*i,2*i,480-4*i,270-4*i),Color(RUST,k*0.42*(1.0-i/12.0)),false,2.0)
	if city.in_combat:
		_blocked.clear()
		var sides := [0,0]
		if fight.target>=0 and fight.target<fight.members.size():
			_mark_enemy(fight.target,true,sides)
		for i in fight.members.size():
			if i!=fight.target:
				_mark_enemy(i,false,sides)
		_reticle()
		_vitals()
		_banner()
		_dodge()
	for hit in _damage:
		var p := _screen(hit.at,0.47)
		if p.is_finite() and Rect2(2,15,476,240).has_point(p):
			var t: float = hit.age/DAMAGE_LIFE
			var dy := roundf((1.0-pow(1.0-t,2.0))*25.0)
			var label := "-%d" % hit.amount
			_label(p.x+hit.side*(16+t*6),p.y-dy,label,Color(PAPER,minf(1.0,3*(1.0-t))),true)
