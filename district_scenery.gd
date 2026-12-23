extends "res://street_architecture.gd"

# Reuse the city's lot widths, setbacks, and mirrored MultiMesh batches. A district
# gets purpose-built guild houses in place of a subset of ordinary guard posts.
const MISTS := [Color("#555e61"),Color("#516970"),Color("#5e6078"),
	Color("#525f50"),Color("#734b40"),Color("#625262")]
const PAVING := [Vector3.ONE,Vector3(0.70,0.96,1.05),Vector3(0.84,0.81,1.13),
	Vector3(0.82,1.02,0.72),Vector3(0.89,0.64,0.60),Vector3(1.03,0.84,0.94)]
const LIGHT := [Vector3.ONE,Vector3(0.81,0.97,1.03),Vector3(0.93,0.89,1.11),
	Vector3(0.87,1.04,0.81),Vector3(1.16,0.84,0.71),Vector3(1.13,0.91,1.01)]
const TRIM_COLORS := [TRIM, Color("#769d9c"),Color("#8ab9c9"),Color("#a7a55d"),
	Color("#c55e32"),Color("#d8ac59")]
const GUILDS := ["","소금 하역장","장미창 공방","가시나무 온실","성채 용광로","왕실 회랑"]
const DARK := Color("#27212b")
const GOLD := Color("#d39e54")
const GLASS := [Color("#447d9e"),Color("#836ba6"),Color("#50a6a0")]
var district := 0
var weather := ShaderMaterial.new()


func build(world: Node2D, heights: Array, material: ShaderMaterial) -> void:
	district = world.chapter
	super.build(world, heights, material)
	for cell: Vector2i in trades:
		if _guild(world._cell(cell),absi(hash(cell)) % 3):
			trades[cell] = GUILDS[district]
	_paving(world.route_points,material)
	_entry_span(material)
	_weather()


func _guild(style: int, variant: int) -> bool:
	return (style==6 and variant!=2) or (style==9 and variant==2) or (style==8 and variant==0)


func _front(width: float, shift: float) -> void:
	if not _guild(kind,variation):
		super._front(width,shift)
		return
	var l := shift-width*0.5
	var base := WOOD if district==1 else STONE.darkened(0.27)
	# Recess the royal portcullis behind the portal rather than covering it.
	_box(l,0,lower-0.53,width,LEDGE,0.269 if district==5 else 0.53,base)
	_box(l,0,lower,width,0.084,0.041,STONE)
	_box(-0.5,LEDGE,-0.59,1.0,_level(12)-LEDGE,0.59,base.darkened(0.22))
	_box(-0.5,0.932,-0.035,1,0.07,0.12,base)
	_box(-0.5,0.99,-0.01,1,0.027,0.117,TRIM_COLORS[district])
	for edge in [l,l+width-0.067]:
		_box(edge,0.08,lower,0.067,0.85,0.057,base.lightened(0.19))
		_box(edge-0.01,0.042,lower,0.087,0.116,0.081,IRON)
		_box(edge-0.01,0.82,lower,0.09,0.087,0.074,TRIM)
	_roof()
	match district:
		1: _winch(shift,width)
		2: _glazier(shift,width)
		3: _bower(shift,width)
		4: _foundry(shift,width)
		5: _court(shift,width)


# Trim along local front (+Z), with the top of each length facing skyward.
func _beam(a: Vector3, b: Vector3, r: float, tone: Color) -> void:
	var d := (b-a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y)<0.95 else Vector3.BACK).normalized()*r
	var v := d.cross(u)
	_quad(a-u-v,a+u-v,b+u-v,b-u-v,tone.darkened(0.13))
	_quad(a+u-v,a+u+v,b+u+v,b+u-v,tone)
	_quad(a+u+v,a-u+v,b-u+v,b+u+v,tone.lightened(0.12))
	_quad(a-u+v,a-u-v,b-u-v,b-u+v,tone)


func _wheel(c: Vector2, r: float, z: float, spokes: int) -> void:
	for i in spokes:
		var a := c+Vector2.from_angle(i*TAU/spokes)*r
		var b := c+Vector2.from_angle((i+1)*TAU/spokes)*r
		_strut(a,b,z,0.043,0.033,OAK.lightened((i%3)*0.07))
		if i%2==0:
			_strut(c,a,z,0.026,0.027,TRIM)
			_box(a.x-0.013,a.y-0.013,z+0.034,0.026,0.026,0.009,IRON)
	_box(c.x-0.052,c.y-0.052,z+0.018,0.104,0.104,0.029,IRON)
	_box(c.x-0.019,c.y-0.019,z+0.047,0.038,0.038,0.02,GOLD)


func _winch(x: float, w: float) -> void:
	var bay := w*0.73
	for i in 8:
		_box(x-bay/2+i*bay/8,0.08,lower,bay/8-0.005,0.76,0.012,OAK.darkened(0.07*(i%3)))
	for y in [0.16,0.71]:
		_box(x-bay/2,y,lower+0.012,bay,0.042,0.021,IRON)
	_strut(Vector2(x-bay*0.48,0.18),Vector2(x+bay*0.48,0.72),lower+0.014,0.039,0.018,WOOD)
	_keg(x-w*0.23,0.049,lower+0.018,0.172)
	_keg(x-w*0.045,0.04,lower+0.014,0.124)
	_wheel(Vector2(0,1.33),0.303,0.028,18)
	# The load and block clear head height even on the narrowest lane.
	for side in [-1.0,1.0]:
		var xx: float = 0.36*side
		_beam(Vector3(xx,0.97,0),Vector3(xx,1.62,0.53),0.035,OAK)
		_box(xx-0.035,1.58,0,0.07,0.081,0.62,WOOD)
	_box(-0.431,1.58,0.52,0.862,0.079,0.081,OAK)
	var hook := (variation-1)*0.165
	_box(hook-0.008,1.233,0.55,0.016,0.36,0.016,TRIM)
	_box(hook-0.047,1.201,0.516,0.094,0.082,0.072,IRON)
	for side in [-1.0,1.0]:
		_beam(Vector3(hook,1.2,0.55),Vector3(hook+side*0.129,1.105,0.55),0.008,TRIM)
	_box(hook-0.14,0.955,0.463,0.28,0.15,0.18,OAK)
	for dx in [-0.118,0.091]:
		_box(hook+dx,0.948,0.457,0.025,0.164,0.194,IRON)


# Twelve faceted petals, with projecting lead seams and an inset amber boss.
func _rose(x: float, y: float, r: float, z: float, count: int) -> void:
	var center := Vector3(x,y,z)
	for i in count:
		var radial := Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/count)
		var a := center+radial.rotated(Vector3.BACK,-PI/count)*r
		var b := center+radial.rotated(Vector3.BACK,PI/count)*r
		var shade: Color = GLASS[(variation+i)%3]
		_quad(center,a,b,center,shade)
		_beam(a,b,r*0.082,TRIM)
		_beam(center,a,r*0.025,IRON)
		var u := Vector3(radial.y,-radial.x,0)
		var mid := center+radial*r*0.55+Vector3.BACK*0.006
		_quad(mid+u*r*0.14,mid+radial*r*0.33,mid-u*r*0.14,mid-radial*r*0.31,
				shade.lightened(0.46),Rect2(-6,0,0,0))
	_box(x-r*0.14,y-r*0.14,z,r*0.28,r*0.28,r*0.043,GOLD)


func _glazier(x: float, w: float) -> void:
	_rose(0,1.375,0.321,0.023,12)
	var bay := w*0.33
	_box(x-bay,0.113,lower,2*bay,0.72,0.012,DARK)
	for i in 3:
		var px := x+(i-1)*bay*0.63
		_box(px-bay*0.22,0.16,lower+0.013,bay*0.44,0.41,0.012,GLASS[(i+variation)%3])
		_rose(px,0.67,bay*0.254,lower+0.025,6)
		for j in 4:
			var py := 0.16+j*0.1
			_strut(Vector2(px-bay*0.22,py),Vector2(px+bay*0.22,py+0.1),lower+0.025,0.014,0.017,IRON)
			_strut(Vector2(px+bay*0.22,py),Vector2(px-bay*0.22,py+0.1),lower+0.025,0.014,0.017,IRON)
	_box(x-bay-0.038,0.111,lower,2*bay+0.076,0.038,0.09,TRIM)


func _bower(x: float, w: float) -> void:
	_box(x-w*0.355,0.071,lower,w*0.71,0.77,0.01,DARK)
	for side in [-1,1]:
		_strut(Vector2(-0.45*side,1.01),Vector2(0.45*side,1.66),0.009,0.046,0.03,OAK)
		for i in 4:
			var a := Vector2(x+side*i*w*0.082,0.084)
			var b := Vector2(x+side*(i-1)*w*0.085,0.81)
			_strut(a,b,lower+0.011,0.022,0.012,WOOD)
	# Bent trunks rooted in the sill. The top boughs project over the street.
	for side in [-1.0,1.0]:
		var p := Vector3(x+w*side*0.26,0.04,lower+0.05)
		for j in 10:
			var q := Vector3(x+side*(w*0.24+sin(j*1.69+variation)*0.097),0.18*j+0.17,
					lerpf(lower+0.048,0.324,smoothstep(0.7,1.72,j*0.18)))
			_beam(p,q,0.043-j*0.002,WOOD)
			var end := p.lerp(q,0.5)+Vector3(side*(0.21 if j%2==0 else -0.14),0.13,0.007)
			if end.y<0.9:
				# Keep the thorn tips and berries behind the collision clearance.
				end.x = clampf(end.x,x-w*0.29,x+w*0.29)
				end.z = lower+0.032
			_beam(p.lerp(q,0.31),end,0.017,Color("#4c4237"))
			_leaves(end, j+variation)
			p = q


func _leaves(at: Vector3, seed_index: int) -> void:
	var moss := Color("#627448").lightened(0.062*(seed_index%4))
	for k in 3:
		var d := Vector3.RIGHT.rotated(Vector3.BACK,seed_index*0.41+2.1*k)
		var v := d.cross(Vector3.BACK)*0.051
		var mid := at+d*0.068+Vector3.BACK*0.024
		_quad(at,mid+v,at+d*0.15,mid-v,moss.lightened(k*0.058))
	if seed_index%3==0:
		_box(at.x-0.03,at.y,at.z+0.022,0.065,0.057,0.036,Color("#c65148"))


func _foundry(x: float, w: float) -> void:
	var r := w*0.303
	var brick := Color("#934d38")
	_box(x-r,0.09,lower,r*2,0.62,0.013,DARK)
	_arch(x,0.452,r,0.344,0.045,lower,0.059)
	for i in 10:
		var p := x-r+r*0.2*i
		var h := 0.15+0.21*(0.5+0.5*sin(i*41.01+variation))
		var glow := Color("#e26631") if i%3 else Color("#ffba55")
		_quad(Vector3(p,0.094,lower+0.018),Vector3(p+r*0.2,0.094,lower+0.018),
				Vector3(p+r*0.193,h,lower+0.018),Vector3(p+r*0.094,h+0.032,lower+0.018),
				glow,Rect2(-6,0,0,0))
		if i%2==1:
			_box(p-0.014,0.094,lower+0.033,0.029,0.42,0.033,IRON)
	_box(x-r,0.494,lower+0.048,r*2,0.045,0.023,IRON)
	for s in [0.0,0.303,-0.303]:
		var h := 1.35 if s else 2.1
		_box(s-0.115,1.023,-0.126,0.23,h,0.303,brick)
		for i in 6:
			_box(s-0.121,1.088+i*0.17,0.161,0.242,0.012,0.024,WOOD)
		for y in [1.11,1.813,0.916+h]:
			_box(s-0.127,y,-0.14,0.254,0.064,0.343,IRON)
		_box(s-0.143,0.996+h,-0.136,0.286,0.079,0.349,STONE)


func _court(x: float, w: float) -> void:
	_gate(x-w/2,w)
	for s in [-1,1]:
		var col: float = x+s*w*0.389
		_box(col-0.032,0.02,lower,0.064,0.93,0.084,TRIM)
		for y in [0.18,0.824]:
			_box(col-0.048,y,lower,0.096,0.04,0.1,GOLD)
		var xx: float = s*0.4
		_box(xx-0.071,1,-0.031,0.142,1.091,0.171,STONE)
		_box(xx-0.081,2.067,-0.057,0.162,0.093,0.208,TRIM)
		_spire(Vector3(xx,2.149,0.05),0.128,0.467,SLATE)
	_banner(0,1.849,0.981,0.171,0.545)


func _spire(base: Vector3, radius: float, h: float, shade: Color) -> void:
	for i in 8:
		var a := Vector3.RIGHT.rotated(Vector3.UP,i*PI/4)*radius
		var b := a.rotated(Vector3.UP,PI/4)
		var tip := base+Vector3.UP*h
		_quad(base+a,base+b,tip+0.044*b,tip+0.044*a,shade.lightened((i%3)*0.047))
	_box(base.x-0.017,base.y+h,base.z-0.017,0.034,0.093,0.034,GOLD)


func _banner(x: float, top: float, h: float, z: float, w: float) -> void:
	var velvet := Color("#773252") if district==5 else Color("#a03827")
	_box(x-w*0.62,top,0,w*1.24,0.027,z+0.035,GOLD)
	for i in 9:
		var len_y := h*(1.0-0.041*absf(4.0-i))
		_box(x-w/2+i*w/9,top-len_y,z,w/9,len_y,0.025,
				GOLD if i in [0,8] else velvet.lightened((i%2)*0.044))
	var y := top-h*0.562
	_box(x-w*0.231,y,z+0.026,w*0.462,0.026,0.01,GOLD)
	for i in [-1,0,1]:
		var a := Vector2(x+i*w*0.17,y)
		_strut(a,a+Vector2(i*w*0.11,(0.47-absf(i)*0.16)*w),z+0.026,w*0.081,0.014,GOLD)


func _upper_details() -> void:
	super._upper_details()
	if kind not in [1,4,7,8,10]:
		return
	match district:
		1:
			for i in 3:
				var p := Vector3(-0.29+i*0.29,1.19,0.13)
				_beam(p+Vector3.FORWARD*0.13,p+Vector3.BACK*0.15,0.026,OAK)
				var end := p+Vector3(0,-0.274,0.125)
				_beam(end,p+Vector3.BACK*0.125,0.009,TRIM)
				_box(end.x-0.033,end.y,end.z,0.062,0.061,0.054,Color("#c57c46"))
		2:
			_rose(0,1.284,0.182,0.159,8)
		3:
			for i in 3:
				var x := -0.27+0.26*i
				var p := Vector3(x,1.653,0.08)
				for j in 5:
					var q := p+Vector3(0.081*sin(j*2.03+i),-0.166,0.041)
					_beam(p,q,0.011,WOOD)
					_leaves(q,i+j+kind)
					p = q
		4:
			for i in 4:
				_box(i*0.26-0.48,1.593,0.102,0.18,0.211,0.171,STONE)
			_box(-0.5,1.474,0.057,1,0.139,0.235,STONE.darkened(0.32))
		5:
			_banner(-0.225,1.6,0.778,0.267,0.266)


func _paving(points: Array, material: ShaderMaterial) -> void:
	_begin()
	var inlay: Color = TRIM_COLORS[district]
	for k in range(1,points.size()-1):
		var spot: Vector2 = points[k]
		var center := Vector3(spot.x,0.006,spot.y)
		var teeth: int = [0,8,12,5,4,6][district]
		var radius := 0.89 if k==12 else 0.56
		var spoke := TAU/teeth
		for i in teeth:
			var d := Vector3.RIGHT.rotated(Vector3.UP,spoke*i+PI*0.5)
			var u := d.cross(Vector3.UP)
			var outer := center+d*radius
			var shoulder := outer-d*0.128
			_quad(center+d*0.154,shoulder-u*0.047,outer,shoulder+u*0.047,inlay)
			for j in 3:
				var a := d.rotated(Vector3.UP,spoke*j/3)
				var b := a.rotated(Vector3.UP,spoke*0.31)
				_quad(center+a*(radius+0.029),center+b*(radius+0.029),
					center+b*(radius+0.064),center+a*(radius+0.064),TRIM)
	var mosaic := MeshInstance3D.new()
	mosaic.mesh = surfaces.commit()
	mosaic.material_override = material
	mosaic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mosaic)


# Pairs of masonry lots flanking each entrance. Abutments are embedded in
# solid cells; the central carriageway stays open even during a high cast.
const WALLS := [[],[Vector2(40.5,38.5),Vector2(44.5,34.5)],
	[Vector2(2.5,35.5),Vector2(6.5,36.5)],[Vector2(8.5,4.5),Vector2(8.5,9.5)],
	[Vector2(49.5,7.5),Vector2(44.5,7.5)],[Vector2(13.5,43.5),Vector2(13.5,36.5)]]


func _entry_span(material: ShaderMaterial) -> void:
	var a: Vector2 = WALLS[district][0]
	var b: Vector2 = WALLS[district][1]
	var right := Vector3(b.x-a.x,0,b.y-a.y).normalized()
	var r := a.distance_to(b)*0.5
	_begin()
	if district==1:
		for level in [1.29,1.88]:
			_box(-r,level,-0.1,2*r,0.114,0.2,OAK)
		for i in 10:
			var x := -r+i*r*0.2
			_strut(Vector2(x,1.304),Vector2(x+0.2*r,1.88),0.008,0.095,0.072,WOOD)
		_wheel(Vector2(0,1.55),0.44,0.123,20)
		for x in [-1.49,1.49]:
			for s in [-1,1]:
				_box(x+0.176*s,1.072,0.112,0.021,0.876,0.021,TRIM)
			_box(x-0.237,0.903,0.064,0.474,0.235,0.215,OAK)
			for s in [-1,1]:
				_box(x+0.168*s,0.898,0.057,0.035,0.245,0.232,IRON)
	elif district==3:
		for i in 27:
			var t := i*PI/27
			var u := (i+1)*PI/27
			var p := Vector3(r*cos(t),0.963+0.587*sin(t),0.082*cos(13*t))
			var q := Vector3(r*cos(u),0.963+0.587*sin(u),0.082*cos(13*u))
			_beam(p,q,0.086,WOOD)
			var stem := p+Vector3(0.092,0.107,0.11)
			for k in range(2,4+i%4):
				var end := stem+Vector3(0.084*sin(i+k),-0.103,0.034)
				_beam(stem,end,0.016,Color("#425134"))
				_leaves(end,k+i)
				stem = end
	else:
		var stone := STONE.darkened(0.38) if district==4 else STONE
		for i in 23:
			var x := -r+i*(2*r/23)
			var w := 2*r/23
			var bottom := 0.931+0.57*sqrt(1.0-pow((x+0.5*w)/r,2))
			_box(x,bottom,-0.12,w-0.003,1.86-bottom,0.24,stone.darkened((i%3)*0.06))
			_box(x,bottom-0.049,-0.163,w-0.002,0.051,0.328,TRIM)
		_box(-r,1.86,-0.15,2*r,0.07,0.30,TRIM)
		if district==2:
			_rose(0,1.557,0.373,0.18,12)
			for x in [-1.0,1.0]:
				_rose(x,1.51,0.208,0.185,8)
		elif district==4:
			for i in range(-8,9):
				var x := i*0.222
				var tip := 1.14+cos(i*0.322)*0.141
				_box(x-0.036,tip,0.177,0.072,1.92-tip,0.073,IRON)
				_spire(Vector3(x,1.92,0.203),0.062,0.19,IRON)
			_box(-r,1.472,0.223,2*r,0.077,0.067,DARK)
			_banner(0,1.91,0.84,0.32,0.675)
		else:
			for x in [-1.79,0.0,1.79]:
				_banner(x,1.854,0.919,0.217,0.629)
				_spire(Vector3(x,1.928,0),0.174,0.66,SLATE)
	var span := MeshInstance3D.new()
	span.mesh = surfaces.commit()
	span.transform = Transform3D(Basis(right,Vector3.UP,right.cross(Vector3.UP)),
			Vector3((a.x+b.x)*0.5,0,(a.y+b.y)*0.5))
	span.material_override = material
	span.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(span)


# One small batch of world-space motes. Wrap positions around the camera and
# fade the edges of the volume, so a moving camera reveals real parallax.
const MOTES := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float clock;
uniform vec3 drift;
uniform vec3 pigment;
uniform vec2 half_size;
varying float opacity;
void vertex() {
	float seed = VERTEX.x * 7.3 + VERTEX.z * 2.2;
	vec3 p = VERTEX + clock * drift;
	p += vec3(cos(clock * 1.45 + seed), 0.0, sin(clock + seed)) * 0.13;
	vec3 offset = p - CAMERA_POSITION_WORLD;
	offset = mod(offset + vec3(4.0,1.35,4.0),vec3(8.0,2.7,8.0)) - vec3(4.0,1.35,4.0);
	float d = length(offset);
	float edge = max(abs(offset.y) / 1.35,d * 0.25);
	opacity = smoothstep(0.65,1.38,d) * (1.0-smoothstep(0.72,1.0,edge));
	opacity *= 0.51 + 0.15 * sin(seed + clock * 1.6);
	vec4 view = VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD+offset,1.0);
	view.xy += (UV*2.0-1.0)*half_size*min(1.0,d*0.63);
	POSITION = PROJECTION_MATRIX * view;
}
void fragment() {
	ALBEDO = pigment;
	ALPHA = opacity;
}
"""


func _weather() -> void:
	var fx := Shader.new()
	fx.code = MOTES
	weather.shader = fx
	var drift := [Vector3.ZERO,Vector3(-0.26,-1.37,0.07),Vector3(0.05,-0.087,0.03),
		Vector3(0.16,-0.24,0.07),Vector3(-0.111,0.271,0.05),Vector3(-0.14,-0.14,0.06)]
	var tones := [TRIM,Color("#b4c4c6"),Color("#9bdcff"),Color("#d4c96c"),
		Color("#ff9244"),Color("#ecd5a0")]
	var size := [Vector2.ZERO,Vector2(0.005,0.026),Vector2(0.009,0.01),
		Vector2(0.012,0.008),Vector2(0.009,0.013),Vector2(0.009,0.008)]
	var c: Color = tones[district]
	weather.set_shader_parameter("pigment",Vector3(c.r,c.g,c.b))
	weather.set_shader_parameter("drift",drift[district])
	weather.set_shader_parameter("half_size",size[district])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1024+district
	_begin()
	for i in (510 if district==1 else 316):
		var p := Vector3(rng.randf()*8.0,rng.randf()*2.7,rng.randf()*8.0)
		for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			surfaces.set_uv(uv)
			surfaces.add_vertex(p)
	var mist := MeshInstance3D.new()
	mist.mesh = surfaces.commit()
	mist.custom_aabb = AABB(Vector3(-4,-2,-4),Vector3(60,5,52))
	mist.material_override = weather
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)
