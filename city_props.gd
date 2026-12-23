extends Node3D

# The shared street shader uses negative UV.x values for untextured surfaces.
const SOLID := -1.0
const DIM_GLASS := -2.0
const SHADOW := -3.0
const LUMINOUS := -6.0
const SHADOW_SIDES := 16
const BOW_TIP := preload("res://pixel_city_models.gd").BOW_TIP

const KINDS := ["warden", "bridge_guard", "bell_keeper", "brigand", "archer", "sentinel"]
const SHADOWS := [
	Vector2(0.13,0.09), Vector2(0.16,0.12), Vector2(0.214,0.158),
	Vector2(0.138,0.09), Vector2(0.155,0.107), Vector2(0.183,0.138),
]

const ELITE_KIND := [-1,1,4,0,5,2]
const ELITE_SCALE := [1.0,1.16,1.10,1.16,1.18,1.12]
const ELITE_CREST := [0.0,0.91,0.88,0.91,0.97,1.16]
var _models: RefCounted
var _rulers := {}
var _creatures := {}
var _halos := {}
const CREATURE_SHADOW := [Vector2.ZERO,Vector2(0.245,0.189),Vector2(0.139,0.083),
	Vector2(0.139,0.242),Vector2(0.233,0.238),Vector2(0.177,0.129)]
var warden := Node3D.new()
var _templates: Array[Dictionary] = []
var _slots: Array[Dictionary] = []
var _material: ShaderMaterial


func build(world: Node2D, models: RefCounted, material: ShaderMaterial) -> void:
	# Share geometry between all instances of each prop. Their transforms are static.
	var meshes := {}
	for prop in world.objects:
		var dim: bool = prop.get("dim", false)
		var key: String = prop.model + ("_dim" if dim else "")
		if not meshes.has(key):
			meshes[key] = _mesh(models.faces_for(prop.model), Vector3.ZERO, prop.shadow, dim)
		var at: Vector2 = prop.position
		_place(self, meshes[key], material, Vector3(at.x, 0, at.y))

	_material = material
	_models = models
	# Each joint has one shared mesh per kind, even with several identical
	# enemies on screen. Only poses and weapon pivots are per combatant.
	for kind in KINDS.size():
		_templates.append(_template(models.faces_for(KINDS[kind]), SHADOWS[kind]))
	if world.chapter>0:
		_elite_template(world.chapter)
	add_child(warden)
	sync(world)


func _template(faces: Array, footprint: Vector2) -> Dictionary:
	var groups := {}
	for face in faces:
		if not groups.has(face.joint):
			groups[face.joint] = []
		groups[face.joint].append(face)
	var parts := {}
	for joint in groups:
		var pivot: Vector3 = groups[joint][0].pivot
		parts[joint] = {"pivot":pivot, "geometry":_mesh(groups[joint],pivot)}
	return {"parts":parts,"shadow":_mesh([],Vector3.ZERO,footprint)}


func _elite_template(style: int) -> Dictionary:
	if not _rulers.has(style):
		_rulers[style] = _template(_models.elite_faces(style),SHADOWS[ELITE_KIND[style]])
	return _rulers[style]


func _creature_template(species: int) -> Dictionary:
	if not _creatures.has(species):
		_creatures[species] = _template(_models.creature_faces(species),CREATURE_SHADOW[species])
	return _creatures[species]


func _build_rig(parent: Node3D, kind: int, style: int, species := 0) -> Dictionary:
	var model := _templates[kind] if style==0 else _elite_template(style)
	if species>0:
		model = _creature_template(species)
	var actor := Node3D.new()
	var torso := Node3D.new()
	var joints := {}
	parent.add_child(actor)
	actor.add_child(torso)
	actor.scale = Vector3.ONE*ELITE_SCALE[style]
	if species in [1,3]:
		torso.scale.y = 1.17
	# Keep the shadow level even when the body leans forward to strike.
	_place(actor, model.shadow, _material, Vector3.ZERO)
	for joint in model.parts:
		var part: Dictionary = model.parts[joint]
		var instance := _place(torso, part.geometry, _material, part.pivot)
		if joint != "":
			joints[joint] = instance
	for weapon in ["halberd", "blade", "mace"]:
		if joints.has(weapon):
			# Preserve the grip in local space while the shoulder rotates.
			var old: Vector3 = joints[weapon].position
			joints[weapon].reparent(joints.left_arm, false)
			joints[weapon].position = old - joints.left_arm.position
	return {"actor":actor, "body":torso, "limbs":joints, "progress":0.0, "release":-1.0}


func sync(world: Node2D) -> void:
	var members: Array = world.fight.members
	while _slots.size() < members.size():
		var host := warden if _slots.is_empty() else Node3D.new()
		if host != warden:
			add_child(host)
		_slots.append({"host":host, "variants":{}, "kind":-1})
	if members.is_empty():
		warden.visible = false
	for i in _slots.size():
		var slot := _slots[i]
		var host: Node3D = slot.host
		host.visible = i<members.size() and members[i].hp>0
		if not host.visible:
			if slot.kind>=0:
				slot.variants[slot.kind].actor.visible = false
				slot.kind = -1
			continue
		var member: Dictionary = members[i]
		var style: int = member.get("elite",0)
		var kind: int = member.kind if style==0 else KINDS.size()+style
		var species: int = member.get("species",0)
		if species>0:
			kind = KINDS.size()+ELITE_KIND.size()+species
		elif style>0:
			member.crest = ELITE_CREST[style]
		if kind != slot.kind:
			if slot.kind >= 0:
				slot.variants[slot.kind].actor.visible = false
			if not slot.variants.has(kind):
				slot.variants[kind] = _build_rig(host,member.kind,style,species)
			slot.kind = kind
			slot.variants[kind].actor.visible = true
			slot.variants[kind].progress = 0.0
			slot.variants[kind].release = -1.0
		var at: Vector2 = member.render_pos
		host.position = Vector3(at.x, 0, at.y)
		host.rotation.y = -member.heading
		_pose(slot.variants[kind],member,world.field.elapsed,i)


func _pose(rig: Dictionary, member: Dictionary, time: float, index: int) -> void:
	var limbs: Dictionary = rig.limbs
	var body: Node3D = rig.body
	var stride: float = member.stride
	var charge: float = member.get("charge",0.0)
	var progress := charge
	if member.windup>0.0:
		progress = 1.0-clampf(member.windup/maxf(member.windup_max,0.001),0.0,1.0)
	elif progress<=0.0 and rig.progress>0.7 and member.stun<=0.0:
		rig.release = time
	rig.progress = progress
	# Ease out of the blow independently of the combatant's recovery period.
	var lift := sin(progress*PI)
	var strike := smoothstep(0.64,0.975,progress)
	if progress<=0.0 and time>=rig.release:
		strike = 1.0-smoothstep(0.0,0.235,time-rig.release)
	var stagger := clampf(member.stun*5.0,0.0,1.0)
	var recoil := smoothstep(0.0,0.15,member.flash)
	var beat := time+index*0.57
	if member.get("species",0)>0:
		_creature_pose(limbs,body,member,beat,progress,lift,strike,recoil,stagger)
		return
	if member.get("ascended",false) or rig.has("halo"):
		_ascended_pose(rig,member,beat)
	limbs.left_leg.rotation.x = stride
	limbs.right_leg.rotation.x = -stride
	body.rotation = Vector3.ZERO
	match member.kind:
		0:
			body.rotation.x = 0.08*lift-0.19*strike
			limbs.right_arm.rotation.x = stride + 1.45*lift + 0.8*strike
			limbs.left_arm.rotation.x = -stride + 0.42*lift
		1:
			# Draw the blade up, brace the shield, then drive the spear forward.
			body.rotation.x = 0.056*lift-0.14*strike
			limbs.right_arm.rotation.x = stride*0.24+lift*0.32
			limbs.left_arm.rotation.x = -stride*0.32-0.23*lift+0.51*strike
			limbs.halberd.rotation.x = -0.25+lift*0.54-strike*1.38
		2:
			# Loose bells and torn mantle lag behind the keeper's shoulders.
			var sway := sin(beat*2.4)
			body.rotation.x = -0.09*strike
			limbs.right_arm.rotation.x = 0.16+stride*0.48+lift*1.25+strike*0.49
			limbs.left_arm.rotation.x = 0.16-stride*0.48+lift*1.25+strike*0.49
			limbs.cape.rotation.x = -0.075-absf(stride)*0.27+sway*0.038
			limbs.cape.rotation.z = 0.037*sin(beat*2.7)
			limbs.bell_center.rotation.x = 0.12*sway+0.55*strike
			limbs.bell_left.rotation.z = 0.17*sin(beat*3.8)-lift*0.45
			limbs.bell_right.rotation.z = 0.17*cos(beat*3.6)+lift*0.45
		3:
			# Hunch forward, twist at the hips, slash diagonally across the body.
			body.rotation.x = -0.08+0.11*lift-0.16*strike
			body.rotation.y = 0.42*lift-0.49*strike
			limbs.right_arm.rotation.x = 0.13+stride*0.69
			limbs.left_arm.rotation.x = 0.28-stride*0.22+0.83*lift+0.49*strike
			limbs.left_arm.rotation.z = -0.58*lift+0.19*strike
			limbs.blade.rotation.x = -0.6+0.47*lift-1.32*strike
			limbs.blade.rotation.z = 0.16+0.38*lift-1.17*strike
			limbs.scarf.rotation.x = -0.22-absf(stride)*0.46+0.07*cos(beat*4.4)
		4:
			_archer_pose(limbs,progress,time-rig.release,stride,stagger,beat)
		5:
			body.rotation.x = 0.057*lift-0.126*strike
			body.rotation.y = 0.25*lift-0.18*strike
			limbs.right_arm.rotation.x = -0.108+stride*0.12+0.084*lift
			limbs.right_arm.rotation.y = -0.3*lift
			limbs.left_arm.rotation.x = -stride*0.2+lift*1.18+strike*0.5
			limbs.left_arm.rotation.z = -lift*0.39
			limbs.mace.rotation.x = -0.22-0.38*lift-1.64*strike
	if member.get("elite",0)>0:
		_elite_pose(limbs,body,member.elite,beat,charge)
	body.rotation.x += 0.19*recoil-0.15*stagger
	body.rotation.z = -0.091*recoil+sin(beat*6.2)*stagger*0.064
	if member.kind!=4:
		limbs.left_arm.rotation.x -= 0.34*stagger
		limbs.right_arm.rotation.x -= 0.29*stagger


func _elite_pose(limbs: Dictionary, body: Node3D, style: int, beat: float, charge: float) -> void:
	var force := sin(charge*PI)
	match style:
		1:
			body.rotation.y = -0.33*force
			limbs.halberd.rotation.z = -0.33+0.98*force
			limbs.left_arm.rotation.x += 0.39*force
		2:
			var spread := 0.32+0.085*sin(beat*2.8)-force*0.70
			limbs.mirror_left.rotation.z = spread
			limbs.mirror_right.rotation.z = -spread
			limbs.mirror_left.rotation.y = -0.12-force*0.46
			limbs.mirror_right.rotation.y = 0.12+force*0.46
		3:
			body.rotation.y = sin(beat*2.2)*0.074
			limbs.left_arm.rotation.z = -0.32-force*0.94
			limbs.right_arm.rotation.z = 0.32+force*0.94
		4:
			body.rotation.y -= 0.39*force
			limbs.left_arm.rotation.z -= 0.7*force
			limbs.left_arm.rotation.x += 0.72*force
		5:
			limbs.wheel.rotation.z = beat*0.42+smoothstep(0,1,charge)*TAU
			limbs.wheel.scale = Vector3.ONE*(1.0+0.17*force)
			limbs.left_arm.rotation.z = -0.23-0.94*force
			limbs.right_arm.rotation.z = 0.23+0.94*force


# The archer's strings and arms have local unit length on Y. Only their
# transforms change during the draw, so the geometry stays shared.
func _span(part: Node3D, start: Vector3, end: Vector3) -> void:
	var offset := end-start
	var basis := Basis(Quaternion(Vector3.UP,offset.normalized()))
	basis.y *= offset.length()
	part.transform = Transform3D(basis,start)


# Solve two equal-length arm bones about a preferred elbow direction.
func _bow_arm(arm: Node3D, bracer: Node3D, shoulder: Vector3, hand: Vector3,
		bend: Vector3) -> void:
	var axis := hand-shoulder
	var length := 0.135
	var reach := maxf(0.0,length*length-axis.length_squared()*0.25)
	var elbow := shoulder.lerp(hand,0.5)+bend.slide(axis.normalized()).normalized()*sqrt(reach)
	_span(arm,shoulder,elbow)
	_span(bracer,elbow,hand)


func _archer_pose(limbs: Dictionary, progress: float, elapsed: float, stride: float,
		stagger: float, beat: float) -> void:
	var follow := 1.0-smoothstep(0.08,0.54,elapsed)
	var aim := maxf(smoothstep(0.0,0.62,progress),follow)
	var draw := smoothstep(0.22,0.88,progress)
	var kick := follow*sin(minf(elapsed*14.0,PI))
	var grip := Vector3(-0.173,0.318+stride*0.088+0.005*sin(beat*2.8),-0.15)
	grip = grip.lerp(Vector3(-0.029,0.445,-0.219-draw*0.033),aim)
	grip.y += kick*0.012-stagger*0.081
	var bow := Basis.from_euler(Vector3(-0.23*(1.0-aim)+kick*0.18,
		1.13*(1.0-aim),0.36-aim*0.62))
	limbs.bow.transform = Transform3D(bow,grip)
	var nock := grip+bow*Vector3(0,0.028,BOW_TIP.z+0.062*draw)
	_span(limbs.top_string,nock,grip+bow*BOW_TIP)
	_span(limbs.bottom_string,nock,grip+bow*(BOW_TIP*Vector3(1,-1,1)))
	limbs.arrow.transform = Transform3D(bow,nock)
	limbs.arrow.visible = elapsed>0.67
	# The string snaps forward at release. The drawing hand follows through
	# past the cheek before settling back to the lowered bow.
	var fingers := nock.lerp(Vector3(0.071,0.465,-0.075+0.045*kick),follow)
	var pull := maxf(draw,follow)
	_bow_arm(limbs.left_arm,limbs.left_bracer,Vector3(-0.096,0.393,0),grip,Vector3(-1,-1,0))
	_bow_arm(limbs.right_arm,limbs.right_bracer,Vector3(0.096,0.393,0),fingers,
		Vector3(1.0,-0.93+pull*1.59,-0.52+0.52*pull))


func _place(parent: Node3D, geometry: ArrayMesh, material: ShaderMaterial, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = geometry
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = at
	parent.add_child(instance)
	return instance


func _mesh(faces: Array, pivot: Vector3, shadow := Vector2.ZERO, dim := false) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for face in faces:
		var corners: PackedVector3Array = face.points
		var normal := (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
		var first := vertices.size()
		var color: Color = face.color
		var surface := SOLID
		if face.get("glow",false):
			surface = LUMINOUS
		elif face.lit:
			color = Color("#94734d") if dim else Color("#374147")
			surface = DIM_GLASS if dim else SOLID
		for corner in corners:
			vertices.append(corner - pivot)
			normals.append(normal)
			colors.append(color)
			uvs.append(Vector2(surface, 0))
		# Model rings point outward with counterclockwise winding. Godot uses clockwise.
		for i in range(1, corners.size() - 1):
			indices.append(first)
			indices.append(first + i + 1)
			indices.append(first + i)
	if shadow != Vector2.ZERO:
		var first := vertices.size()
		for i in SHADOW_SIDES:
			var angle := TAU * i / SHADOW_SIDES
			vertices.append(Vector3(sin(angle) * shadow.x, 0.001, cos(angle) * shadow.y))
			normals.append(Vector3.UP)
			colors.append(Color("#12151a"))
			uvs.append(Vector2(SHADOW, 0))
		for i in range(1, SHADOW_SIDES - 1):
			indices.append(first)
			indices.append(first + i + 1)
			indices.append(first + i)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_TEX_UV] = uvs
	data[Mesh.ARRAY_INDEX] = indices
	var geometry := ArrayMesh.new()
	geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return geometry


func _ascended_pose(rig: Dictionary, member: Dictionary, beat: float) -> void:
	var style: int = member.elite
	if not rig.has("halo"):
		if not _halos.has(style):
			_halos[style] = _mesh(_models.ascended_faces(style),Vector3.ZERO)
		var height := 0.49 if style in [0,5] else 0.416
		rig.halo = _place(rig.body,_halos[style],_material,Vector3(0,height,0.224))
		rig.raised = beat
	var halo: Node3D = rig.halo
	halo.visible = member.get("ascended",false)
	if not halo.visible:
		rig.raised = beat
		return
	var pulse := sin(beat*(7.3 if style==4 else 3.5))
	var emerge := smoothstep(0.0,0.37,beat-rig.raised)
	halo.scale = Vector3.ONE*(0.19+0.81*emerge)*(1.0+0.06*pulse)
	if style in [0,5]:
		halo.rotation.z = -beat*0.63
	else:
		halo.rotation.x = 0.09*pulse
		halo.rotation.z = 0.053*cos(beat*3.1)


func _creature_pose(limbs: Dictionary, body: Node3D, m: Dictionary, beat: float, progress: float,
		lift: float, strike: float, recoil: float, stagger: float) -> void:
	var stride: float = m.stride
	var sway := sin(beat*3.2)
	body.position = Vector3.ZERO
	body.rotation = Vector3(0.125*recoil-0.13*stagger,0.0,-0.08*recoil)
	match m.species:
		1:
			body.position.y = 0.008*sway+0.024*lift
			limbs.legs_a.rotation.z = stride*0.26
			limbs.legs_b.rotation.z = -stride*0.26
			limbs.legs_a.rotation.y = -stride*0.31
			limbs.legs_b.rotation.y = stride*0.31
			var pinch := 0.09+0.054*sway-0.27*lift+0.41*strike
			limbs.left.rotation.y = -pinch
			limbs.right.rotation.y = pinch
			limbs.left.rotation.x = 0.29+0.49*lift+0.046*sway
			limbs.right.rotation.x = 0.29+0.49*lift-0.046*sway
		2:
			body.position.y = 0.034*sway
			body.rotation.y = 0.19*sway*(1.0-progress)
			limbs.eye.scale = Vector3.ONE*(1.0+0.49*lift-0.13*strike)
			limbs.ring.rotation.z = beat*0.51+progress*PI/2
			limbs.ring.scale = Vector3.ONE*(1.0-0.32*lift+0.09*strike)
			limbs.left.rotation.z = -0.14+0.33*sway-0.82*lift
			limbs.right.rotation.z = 0.14-0.33*sway+0.82*lift
		3,4:
			var motion := stride*(1.13 if m.species==3 else 0.63)
			limbs.frontL.rotation.x = motion
			limbs.frontR.rotation.x = -motion
			limbs.backL.rotation.x = -motion
			limbs.backR.rotation.x = motion
			if m.species==3:
				body.position.y = -0.042*lift+0.106*strike+0.021*absf(stride)
				body.rotation.x += -0.18*lift+0.077*strike
				limbs.tail.rotation.y = 0.22*sin(beat*7.8)
				limbs.tail.rotation.x = -0.29*lift
				limbs.jaw.rotation.x = 0.05*sway+0.14*lift-0.22*strike
				limbs.frontL.rotation.x += 1.21*strike
				limbs.frontR.rotation.x += 1.21*strike
				limbs.backL.rotation.x -= 0.83*strike
				limbs.backR.rotation.x -= 0.83*strike
			else:
				body.rotation.z += 0.088*stride
				limbs.head.rotation.x = 0.09*sway+0.61*lift+0.41*strike
				limbs.head.position.z = -0.168+0.066*lift-0.034*strike
		5:
			var flap := sin(beat*6.1)
			body.position.y = 0.106+0.119*lift-0.027*strike+0.028*flap
			body.rotation.x += 0.082*lift-0.36*strike
			limbs.left_wing.rotation.y = 0.24+flap*0.42-0.71*strike
			limbs.right_wing.rotation.y = -limbs.left_wing.rotation.y
			limbs.left_wing.rotation.z = -0.13-0.33*lift
			limbs.right_wing.rotation.z = -limbs.left_wing.rotation.z
			limbs.left_leg.rotation.x = 0.17*stride-0.41*strike
			limbs.right_leg.rotation.x = -0.17*stride-0.41*strike
			limbs.left.rotation.x = 0.29*lift+0.83*strike
			limbs.right.rotation.x = limbs.left.rotation.x
			limbs.left.rotation.y = 0.42*lift-0.27*strike
			limbs.right.rotation.y = -limbs.left.rotation.y
