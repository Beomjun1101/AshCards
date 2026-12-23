extends Node3D

# The shared street shader uses negative UV.x values for untextured surfaces.
const SOLID := -1.0
const DIM_GLASS := -2.0
const SHADOW := -3.0
const SHADOW_SIDES := 16

var warden := Node3D.new()
var body: Node3D
var limbs: Dictionary
var _rigs: Array[Dictionary] = []
var _current := -1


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

	add_child(warden)
	_build_rig(models.faces_for("warden"), material, Vector2(0.13,0.09))
	_build_rig(models.faces_for("bridge_guard"), material, Vector2(0.16,0.12))
	_build_rig(models.faces_for("bell_keeper"), material, Vector2(0.214,0.158))
	sync(world)


func _build_rig(faces: Array, material: ShaderMaterial, footprint: Vector2) -> void:
	var actor := Node3D.new()
	var torso := Node3D.new()
	var joints := {}
	actor.visible = false
	warden.add_child(actor)
	actor.add_child(torso)
	# Keep the shadow level even when the body leans forward to strike.
	_place(actor, _mesh([], Vector3.ZERO, footprint), material, Vector3.ZERO)
	var groups := {}
	for face in faces:
		if not groups.has(face.joint):
			groups[face.joint] = []
		groups[face.joint].append(face)
	for joint in groups:
		var pivot: Vector3 = groups[joint][0].pivot
		var part := _place(torso, _mesh(groups[joint], pivot), material, pivot)
		if joint != "":
			joints[joint] = part
	if joints.has("halberd"):
		# Preserve the weapon's grip while the shoulder and wrist turn independently.
		joints.halberd.reparent(joints.left_arm)
	_rigs.append({"actor": actor, "body": torso, "limbs": joints})


func sync(world: Node2D) -> void:
	warden.visible = world.enemy_hp > 0
	if not warden.visible:
		return
	var stage: int = world.stage
	if stage != _current:
		if _current >= 0:
			_rigs[_current].actor.visible = false
		_current = stage
		_rigs[stage].actor.visible = true
		body = _rigs[stage].body
		limbs = _rigs[stage].limbs
	var at: Vector2 = world.render_enemy
	warden.position = Vector3(at.x, 0, at.y)
	warden.rotation.y = -world.render_enemy_heading
	var stride: float = world.render_stride
	limbs.left_leg.rotation.x = stride
	limbs.right_leg.rotation.x = -stride
	var progress := 1.0 - clampf(world.enemy_windup / world.WINDUP_TIME, 0.0, 1.0)
	var lift := sin(progress * PI)
	var strike := smoothstep(0.62, 0.96, progress) if world.enemy_windup > 0.0 else smoothstep(1.22, 1.5, world.enemy_recovery)
	match stage:
		0:
			body.rotation.x = -0.17 * lift
			limbs.right_arm.rotation.x = stride
			limbs.left_arm.rotation.x = -stride
		1:
			# Draw the blade up, brace the shield, then drive the spear forward.
			body.rotation.x = 0.056 * lift - 0.14 * strike
			limbs.right_arm.rotation.x = stride * 0.24 + lift * 0.32
			limbs.left_arm.rotation.x = -stride * 0.32 - 0.23 * lift + 0.51 * strike
			limbs.halberd.rotation.x = -0.25 + lift * 0.54 - strike * 1.38
		2:
			# The keeper heaves both sleeves. Its torn mantle and loose bells
			# swing from their own pivots, lagging behind the shoulders.
			var time: float = world.field.elapsed
			var sway := sin(time * 2.4)
			body.rotation.x = -0.09 * strike
			limbs.right_arm.rotation.x = 0.16 + stride * 0.48 + lift * 1.25 + strike * 0.49
			limbs.left_arm.rotation.x = 0.16 - stride * 0.48 + lift * 1.25 + strike * 0.49
			limbs.cape.rotation.x = -0.075 - absf(stride) * 0.27 + sway * 0.038
			limbs.cape.rotation.z = 0.037 * sin(time * 2.7)
			limbs.bell_center.rotation.x = 0.12 * sway + 0.55 * strike
			limbs.bell_left.rotation.z = 0.17 * sin(time * 3.8) - lift * 0.45
			limbs.bell_right.rotation.z = 0.17 * cos(time * 3.6) + lift * 0.45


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
		if face.lit:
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
