extends RefCounted

# A beat uses a local 72-pixel stage centred on the hit. The same drawing
# instructions run on the street, over the hand and in the card catalogue.
const O := Vector2.ZERO
const COLD := Color("#6adeff")
const FIRE := Color("#ff782f")
const GOLD := Color("#ffcd66")
const GROW := Color("#90de86")
const DARK := Color("#bf96fb")
const WIND := Color("#79e5ce")
const BLOOD := Color("#ff7d89")
const IRON := Color("#a5bcf2")
const INK := Color("#241d37")

var canvas: Object
var ink: Color
var light: Color
var shadow: Color
var fade: float
var t: float
var u: float
var r: float


static func pigment(action: String, tint: Color) -> Color:
	match action:
		"frost","ice","rain","river","splash","drop","ripple","vortex": return COLD
		"scorch","blaze","flame","coal","brand","rust": return FIRE
		"steps","dash","wind","turn","leap","push","left","right","slide","feather","clear","rise": return WIND
		"heart","band","heal","wire","hunt","fear","blade","crack": return BLOOD
		"thorn","leaf","seed","flower","root","vine","purify","tea","rest": return GROW
		"eclipse","ash","smoke","shade","hush","veil","ghost","song","lure","crow","echo","mist","swap": return DARK
		"shield","dome","gear","wall","brick","anchor","spear","fence","gate","trap","lock","cuff","parry": return IRON
		"sun","lamp","beam","flash","spark","bolt","bell","star","coin","key","clock","sign": return GOLD
	return tint.lerp(Color.WHITE,0.19)


func stroke(a: Vector2,b: Vector2,w:=1.4,c:=Color.TRANSPARENT) -> void:
	var color := light if c==Color.TRANSPARENT else c
	if a.distance_squared_to(b)<0.01:
		return
	canvas.draw_line(a,b,shadow,w+2.0)
	canvas.draw_line(a,b,color,w)


func line(x: float,y: float,X: float,Y: float,w:=1.4,c:=Color.TRANSPARENT) -> void:
	stroke(Vector2(x,y),Vector2(X,Y),w,c)


func arc(at: Vector2, x: float, y: float, start:=0.0, span:=TAU, w:=1.5,c:=Color.TRANSPARENT) -> void:
	var points := PackedVector2Array()
	for i in 21:
		points.append(at+Vector2.from_angle(start+span*i/20)*Vector2(x,y))
	canvas.draw_polyline(points,shadow,w+2)
	canvas.draw_polyline(points,ink if c==Color.TRANSPARENT else c,w)


func jewel(at: Vector2,half: Vector2,angle:=0.0) -> void:
	var x := Vector2.from_angle(angle)*half.x
	var y := Vector2.from_angle(angle+PI/2)*half.y
	canvas.draw_colored_polygon(PackedVector2Array([at-x,at-y,at+x,at+y]),ink)
	canvas.draw_colored_polygon(PackedVector2Array([at-x,at-y,at+y]),light)


func ray(a: float,lo: float,hi: float,w:=1.6) -> void:
	var dir := Vector2.from_angle(a)
	stroke(dir*lo,dir*hi,w)


func box(at: Vector2,half: Vector2) -> void:
	var rect := Rect2(at-half,half*2)
	canvas.draw_rect(rect.grow(1),shadow,false,2.0)
	canvas.draw_rect(rect,ink,false,1.6)


func plus(at: Vector2,s: float) -> void:
	stroke(at-Vector2(s,0),at+Vector2(s,0),3,ink)
	stroke(at-Vector2(0,s),at+Vector2(0,s),3,light)


func beat(action: String, phase: float, tint: Color, opacity: float) -> void:
	t = phase
	u = 1.0-(1.0-t)*(1.0-t)
	r = 6+27*u
	fade = opacity*smoothstep(0,0.08,t)*(1.0-smoothstep(0.56,1,t))
	ink = Color(pigment(action,tint).lerp(tint,0.12),fade)
	light = Color(ink.lerp(Color("#fffde2"),0.72),fade)
	shadow = Color(INK,fade*0.72)
	match action:
		"blaze","flame","scorch":
			var count := 5 if action=="blaze" else (7 if action=="scorch" else 3)
			for i in count:
				var x := (i-(count-1)*0.5)*(9.0 if count==7 else 7.0)*u
				var h := (21+8*sin(i*3.7+t*7))*(0.4+u)
				var y := 27.0 if count==7 else 13.0-19*t
				var tip := Vector2(x+sin(8*t+i)*5,y-h)
				var heel := Vector2(x,y)
				stroke(heel,tip,5.0,ink)
				stroke(heel,heel.lerp(tip,0.56),2.4)
				jewel(tip+Vector2(0,-5),Vector2(1.6,4))
			if count==7: arc(Vector2(0,24),r,6)
			if count==5: arc(O,r*0.74,r*0.74,-PI,PI,3)
		"brand":
			arc(O,28-15*u,28-15*u,PI*t,5.7,2.5)
			for i in 3:
				var d := Vector2.from_angle(-PI/2+i*TAU/3)
				stroke(d*16,d.rotated(TAU/3)*16,2.0)
			jewel(O,Vector2(3,10))
		"coal","ash","dust","rust","seed":
			for i in 14:
				var a := i*2.4
				var p := Vector2.from_angle(a)*(6+3*(i%6))
				match action:
					"coal": p += Vector2(sin(a+t*5)*5,-33*t)
					"ash": p += Vector2(24*t-12,26*t-13)
					"dust": p = p*Vector2(2*u,0.45)+Vector2(0,20-14*t)
					"rust": p = Vector2(p.x,p.y+18*t*t)
					"seed": p = p.rotated(t*3)*(0.4+u)
				jewel(p,Vector2(1+i%2,2+i%3),a+t)
		"ice":
			for i in 5:
				var x := (i-2)*11
				var h := (20-absf(x)*0.45)*u+2
				jewel(Vector2(x,23-h),Vector2(5,h),x*0.022)
		"frost":
			for i in 6:
				var a := i*PI/3+t*0.4
				var d := Vector2.from_angle(a)
				ray(a,2,r*0.81,2)
				for side in [-1,1]:
					stroke(d*r*0.43,d.rotated(side*0.35)*r*0.65,1.5,ink)
		"rain","drop":
			for i in (8 if action=="rain" else 1):
				var f := fmod(t+0.137*i,1)
				var p := Vector2((i-3.5)*8 if action=="rain" else 0,72*f-40)
				jewel(p,Vector2(1.8,10) if action=="rain" else Vector2(6,11),0.2 if i else 0.0)
				if f>0.7: arc(Vector2(p.x,18),10*(f-0.7)*4,3)
		"ripple","echo","ring":
			var flat := action=="ripple"
			var center := Vector2(0,19) if flat else O
			for i in (1 if action=="ring" else 3):
				var s := 3+fmod(t+i/3.0,1)*31
				arc(center,s,s*0.27 if flat else s,0,TAU,3 if action=="ring" else 1.4,light if i==0 else ink)
		"river","wind","wire","band","song":
			for i in (1 if action=="wire" else 3):
				var last := O
				for j in 13:
					var x := j*5-30.0
					var y := sin(j*0.56+t*6+i)*(2 if action=="band" else 6)
					match action:
						"river": y += 12+i*5
						"wind": y += -x*0.3+i*8-8
						"band": y += x*0.45+i*5-5
						"wire": y += x*(1-2*u)
						"song": y += i*5-10*t
					var p := Vector2(x,y)
					if j>0: stroke(last,p,3.0 if action=="band" else 1.4,ink if i!=1 else light)
					last = p
				if action=="song":
					var note := Vector2(i*18-18,-12*t+5*sin(i+t*5))
					jewel(note,Vector2(4,3))
					stroke(note,note+Vector2(1,-11))
		"splash","burst","spark","star":
			var n := 4 if action=="star" else (9 if action=="spark" else 12)
			for i in n:
				var a := i*TAU/n
				var d := Vector2.from_angle(a)
				if action=="splash":
					var p := Vector2(cos(a)*r,21-(16+i%4*8)*sin(t*PI))
					jewel(p,Vector2(2,5),a*0.55)
				elif action=="star": jewel(d*r*0.57,Vector2(3,r*0.56),a+PI/2)
				elif action=="spark": ray(a+t,r*0.78,r+i%3*4)
				else: jewel(d*r,Vector2(2+i%2,5+i%5),a+PI/2)
		"vortex","spin","pull","push","turn":
			var sign_dir := -1 if action=="pull" else 1
			var n := 2 if action=="turn" else (5 if action=="vortex" else 3)
			for i in n:
				var a := i*TAU/n+sign_dir*t*4
				var s: float = 36-30*u if action=="pull" else (r if action=="push" else 26-i*2)
				var center := Vector2(0,18-i*5) if action=="vortex" else O
				var y := s*0.34 if action=="vortex" else s
				arc(center,s,y,a,1.6,2.4)
				var p := center+Vector2(cos(a),sin(a))*Vector2(s,y)
				if action=="spin": stroke(p,O)
				else: jewel(p,Vector2(3,6),a)
		"bolt","crack","break":
			var n := 3 if action=="bolt" else (6 if action=="crack" else 2)
			for i in n:
				var p := Vector2((i-1)*19,-44) if action=="bolt" else O
				for j in 6:
					var d := Vector2(sin(j*8+i*2+floorf(t*7))*11,11) if action=="bolt" else Vector2.from_angle(i*TAU/n+0.6*sin(j*5+i))*r/5
					stroke(p,p+d,3,ink)
					stroke(p,p+d,1)
					p += d
				if action=="break": jewel(p,Vector2(5,7),i+t)
		"beam","flash","sun","lamp","eclipse":
			if action=="beam":
				for i in [-1,1]: line(i*5,-52,i*17*u,22,3.0,ink)
				line(0,-48,0,21,4)
				arc(Vector2(0,21),17*u,4)
			elif action=="flash":
				line(-r*1.5,0,r*1.5,0,3)
				jewel(O,Vector2(5,26*u))
				arc(O,r*0.6,r*0.6)
			else:
				var p := Vector2(0,-13*u)
				var radius := 7 if action=="lamp" else 16
				for i in 12:
					var d := Vector2.from_angle(i*PI/6+t*0.7)
					stroke(p+d*(radius+2),p+d*(radius+6+i%2*6),1.5,ink)
				canvas.draw_circle(p,radius,Color(ink,fade*0.35))
				arc(p,radius,radius,0,TAU,2.1,light)
				if action=="eclipse": canvas.draw_circle(p+Vector2(23-40*t,0),15,Color(INK,fade))
				if action=="lamp": box(p,Vector2(8,11))
		_: _structure(action)


func _structure(action: String) -> void:
	match action:
		"wall","brick","bridge","tiles","fence","gate","window":
			var floor_level := action in ["bridge","tiles"]
			if action in ["wall","brick"] or floor_level:
				var n := 5 if floor_level else 3
				for i in n:
					var y := 23-i*7*u if floor_level else 22-(i+1)*12*u
					var w := 22-i*3 if floor_level else 24
					if action in ["brick","tiles"]:
						for j in 3:
							box(Vector2((j-1)*w*0.68+(i%2)*4,y),Vector2(w*0.31,2.5 if floor_level else 5))
					else: box(Vector2(0,y),Vector2(w,2.6 if floor_level else 5))
			else:
				for i in 5:
					var x := (i-2)*10
					var h := (25.0 if action=="fence" else 39.0)*u
					line(x,20,x,20-h,2,ink)
					if action=="fence": jewel(Vector2(x,18-h),Vector2(3,6))
				line(-23,12,23,12)
				if action=="gate": arc(O,22,23,PI,PI)
				if action=="window":
					box(O,Vector2(22,21))
					line(-22,-3,22,-3)
		"shield","parry","dome","anchor","balance":
			if action=="shield":
				for i in [-1,1]:
					line(0,-r*0.7,i*r*0.68,-r*0.47,2,ink)
					line(i*r*0.68,-r*0.47,i*r*0.53,r*0.33,2)
					line(i*r*0.53,r*0.33,0,r*0.84,2,ink)
				jewel(O,Vector2(4,r*0.52))
			elif action=="parry":
				arc(O,r,r,-2.9+t,2.5,3,light)
				arc(O,r+5,r+5,-2.6+t,1.9)
				line(-14,18,17,-19,3)
			elif action=="dome":
				for w in [0.42,1.0]: arc(Vector2(0,18),w*r,r*1.25,PI,PI,1.8)
				arc(Vector2(0,18),r,7)
			elif action=="anchor":
				line(0,-18,0,r*0.6,3)
				arc(Vector2(0,-18),5,5)
				arc(O,r*0.63,r*0.63,0.22,2.7,3)
				line(-12,-6,12,-6)
			else:
				var lift := sin(t*7)*10
				line(-24,lift,24,-lift,2)
				line(0,-6,0,18)
				for i in [-1,1]:
					arc(Vector2(i*22,-lift*i+9),8,6,0,PI)
					line(i*22,-lift*i,i*22,-lift*i+9)
		"root","thorn","vine","flower","leaf","feather":
			if action=="flower":
				for i in 8:
					var a := i*PI/4+t
					jewel(Vector2.from_angle(a)*r*0.51,Vector2(5,r*0.45),a+PI/2)
				arc(O,6,6)
			elif action in ["leaf","feather"]:
				for i in (5 if action=="leaf" else 1):
					var a := i*2.4+t
					var p := Vector2(cos(a)*21,(t-0.5)*34+sin(a)*7)
					var d := Vector2.from_angle(a)
					jewel(p,Vector2(4,8 if action=="leaf" else 19),a)
					stroke(p-d.orthogonal()*10,p+d.orthogonal()*12,1)
			else:
				for side in [-1,1]:
					var p := Vector2(24*side,24)
					for i in 9:
						var curve := sin(i*0.85+t*3)*10 if action=="vine" else cos(i*3.1)*4
						var next := Vector2(side*(24-i*2+curve),24-i*6*u)
						stroke(p,next,2.2,ink)
						if action=="root": stroke(p,p+Vector2(-side*9,-7*u))
						if action=="thorn": jewel(p,Vector2(2,7),side)
						p = next
		"clock","gear","coin","compass","swap","back":
			var rx := 18.0 if action!="coin" else absf(cos(t*8))*14+1
			var count := 8 if action=="gear" else 12
			if action in ["back","swap"]:
				for i in (1 if action=="back" else 2):
					var a := PI*i-t*4
					arc(O,24,24,a,4.5 if action=="back" else 2.2,2)
					jewel(Vector2.from_angle(a)*24,Vector2(4,8),a)
				if action=="back": line(11,0,-12,0,2)
			else:
				arc(O,rx,18,0,TAU,2.2)
				if action=="coin": arc(O,rx*0.71,14)
				else:
					for i in count:
						var a := i*TAU/count+(t*2 if count==8 else 0.0)
						ray(a,17,24 if count==8 else 20,6 if count==8 else 1.5)
					if action=="clock":
						ray(-t*6,0,16)
						ray(-t,0,10,2)
					if action=="gear": arc(O,8,8)
					if action=="compass": jewel(O,Vector2(4,19),sin(t*5))
		"cuff","trap","lock","key":
			if action=="cuff":
				for i in 9:
					var x := (i-4)*6
					arc(Vector2(x,sin(i+t*6)*5),4,2.5+i%2*2)
			elif action=="trap":
				for s in [-1,1]:
					var y: float = 20-s*(22-16*u)
					line(-23,y,23,y,2)
					for i in 6: jewel(Vector2(i*8-20,y+s*3),Vector2(3,6))
			elif action=="lock":
				box(Vector2(0,7),Vector2(15,10))
				arc(Vector2(0,-4),10,20-9*u,PI,PI,3)
				line(0,4,0,10,3)
			else:
				var x := 15*u-18
				arc(Vector2(x-8,-4),8,8)
				line(x,-4,x+23,-4,3)
				for i in [15,22]: line(x+i,-4,x+i,5,3)
		"eye","scan","hunt","track","mark","ruler":
			match action:
				"eye":
					arc(O,26,13*sin(PI*t)+1)
					arc(Vector2(14*sin(t*6),0),6,6,0,TAU,3,light)
				"scan":
					for i in 3: line(-25,55*t-28-i*4,25,55*t-28-i*4,1.4,ink)
					for s in [-1,1]: line(s*25,-24,s*25,24)
				"ruler":
					line(-r,0,r,0)
					for i in 13: line(i*5-30,0,i*5-30,-4-i%3*4)
				"mark":
					for s in [-1,1]: line(16*s,-20*u,-16*s,20*u,3,ink)
					jewel(O,Vector2(5,6))
				"track","hunt":
					var rr := 34-21*u
					for i in 4:
						var a := i*PI/2
						if action=="track": arc(O,rr,rr,a+0.4,0.72,3)
						else: ray(a,rr-5,rr+8)
					if action=="hunt": arc(O,rr,rr)
		"heart","heal","purify","rest","tea":
			match action:
				"heart":
					var s := 1+0.2*sin(t*12)
					for side in [-1,1]:
						arc(Vector2(9*side,-6)*s,9*s,10*s,PI,PI,2.8)
						line(18*side*s,-6*s,0,16*s,2.8,ink)
					line(-15,1,-5,1)
					line(-5,1,0,-6)
					line(0,-6,5,7)
					line(5,7,15,1)
				"heal":
					for i in 4: plus(Vector2(i*13-20,18-t*38+sin(i*4)*8),4+i%2*2)
				"purify":
					for i in 3: arc(Vector2(0,18-36*t+i*6),r-i*2,5)
					plus(Vector2(0,-17),7)
				"rest":
					for i in 3: arc(Vector2(0,-t*14+i*6),21-i*4,11,0.28,2.58)
				"tea":
					arc(Vector2(0,4),14,13,0,PI,2)
					line(-16,3,16,3)
					for i in 3: arc(Vector2(i*8-9,-7-t*10),3,7,-2,3)
		_: _motion(action)


func _motion(action: String) -> void:
	match action:
		"left","right","dash","brake","slide","leap","rise","slam","split","fork","path","steps":
			match action:
				"left","right","split":
					for side in [-1,1]:
						if (side==-1 and action=="right") or (side==1 and action=="left"): continue
						for j in 2:
							var x: float = side*(r-j*11)
							line(x-9*side,-13,x,0,2.4)
							line(x-9*side,13,x,0,2.4,ink)
				"steps","path":
					for j in 6:
						var p := Vector2((1-j%2*2)*6 if action=="steps" else 0,25-j*9-t*8)
						if action=="steps": jewel(p,Vector2(3,6),0.2)
						else:
							stroke(p+Vector2(-6,3),p)
							stroke(p+Vector2(6,3),p)
				"fork":
					line(0,24,0,-22*u)
					for side in [-1,1]:
						line(0,6,side*r,-12,2,ink)
						jewel(Vector2(side*r,-12),Vector2(3,6),side)
				"leap":
					arc(Vector2(0,18),26,39,PI,PI*u)
					jewel(Vector2(-26*cos(u*PI),18-39*sin(u*PI)),Vector2(4,6))
				"brake":
					for i in 3: line(13-i*7,-16,13-i*7,16,3)
					line(-r,0,0,0,2,ink)
				"rise","slam":
					var s := -1 if action=="rise" else 1
					for j in 5:
						var x := (j-2)*9
						var y := s*(u*42-20)
						line(x,y-s*(19+j%2*11),x,y,2)
					arc(Vector2(0,s*20),r,6)
				"dash","slide":
					for i in 6:
						var y := i*4-11+(16 if action=="slide" else 0)
						line(-33+t*20,y,8+u*18,y-i%2*8,1.5,ink if i%2 else light)
		"mist","smoke","shade","veil","ghost","hush","clear","fear":
			match action:
				"ghost","fear":
					for s in [-1,1]:
						var x: float = s*(r if action=="ghost" else 8)
						var y := -t*15
						arc(Vector2(x,y),9,13,PI,PI)
						for j in [-1,1]:
							line(x+j*9,y,x+j*7+s*4,y+18,2,ink)
							jewel(Vector2(x+j*4,y),Vector2(2,4))
					if action=="fear": ray(-PI/2,27,r+11,3)
				"hush":
					arc(O,18,18,0,TAU,2)
					line(-21,21,21,-21*u,3)
				"clear":
					for i in [-1,1]:
						arc(Vector2(i*r,2),11,23,PI/2*i,PI)
				"veil","shade":
					for i in 7:
						var x := (i-3)*7.0
						var y := 18-17*sin(t*PI+i*0.45)
						line(x,-21,x+sin(i+t*6)*6,y,5,Color(INK,fade*0.8))
						if action=="veil": line(x,-21,x+4,y,1,ink)
					if action=="shade": arc(O,r*0.6,r*0.6,0,PI,3)
				"smoke","mist":
					for i in 7:
						var p := Vector2((i-3)*8,7*sin(i+t*5)-t*19)
						var h := 10 if action=="smoke" else 4
						arc(p,9+t*5,h,PI,PI,3,Color(ink,fade*0.63))
						arc(p,10,h,0,PI,6,Color(INK,fade*0.5))
		"spear","blade":
			if action=="spear":
				line(-26,26,16,-16,3)
				jewel(Vector2(1,-1)*r*0.6,Vector2(5,14),PI/4)
			else:
				arc(O,27,21,-3.6+u*2,2.4,3.8,light)
				arc(O,24,17,-3.8+u*2,2.0,2.6)
		"bell","lure","crow":
			var p := Vector2(sin(PI*2*t)*9,-13*u)
			if action=="bell":
				arc(p,12,15,PI,PI,2)
				stroke(p+Vector2(-17,4),p+Vector2(17,4),3)
				jewel(p+Vector2(0,9),Vector2(4,4))
			elif action=="crow":
				for s in [-1,1]:
					stroke(p,p+Vector2(14*s,13*sin(t*10)),3)
					stroke(p+Vector2(14*s,13*sin(t*10)),p+Vector2(27*s,-2),2,ink)
			else:
				arc(p,8,8)
				stroke(p+Vector2(0,8),p+Vector2(0,28),3)
				stroke(p+Vector2(-12,15),p+Vector2(12,15))
		"flag","sign","paper","mirror","stone","gem":
			match action:
				"flag","sign":
					line(-10,-22,-10,22,2.5)
					var y := sin(t*7)*7 if action=="flag" else 0.0
					for j in [-17,-3]: line(-10,j,17,j+y,2,ink)
					line(17,y-17,17,y-3)
					if action=="sign": line(-20,8,9,8,4,ink)
				"paper","mirror":
					var half := Vector2(12+sin(t*6)*4,19)
					box(O,half)
					if action=="paper":
						for i in 4: line(-7,i*6-12,7,i*6-12)
					else:
						for i in 2: line(-11,7+t*9-i*6,11,-15+t*9-i*6,2)
				"stone","gem":
					if action=="gem":
						jewel(O,Vector2(12,19),sin(t*4)*0.3)
						arc(O,r,7)
					else:
						for i in 6: jewel(Vector2(cos(i*3.8)*r,22-sin(PI*t)*i*7),Vector2(5,6),i+t*4)
		_: assert(false,"Unknown spell beat "+action)
