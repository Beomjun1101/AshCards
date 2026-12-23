extends Node3D

# The shared street shader uses negative UV.x values for untextured surfaces.
const SOLID := -1.0
const DIM_GLASS := -2.0
const SHADOW := -3.0
const SHADOW_SIDES := 16

var warden := Node3D.new()
var body := Node3D.new()
var limbs: Dictionary = {}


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
	warden.add_child(body)
	# Keep the contact shadow level when the upper body leans forward to strike.
	_place(warden, _mesh([], Vector3.ZERO, Vector2(0.13, 0.09)), material, Vector3.ZERO)
	var groups := {}
	for face in models.faces_for("warden"):
		if not groups.has(face.joint):
			groups[face.joint] = []
		groups[face.joint].append(face)
	for joint in groups:
		var pivot: Vector3 = groups[joint][0].pivot
		var part := _place(body, _mesh(groups[joint], pivot), material, pivot)
		if joint != "":
			limbs[joint] = part
	sync(world)


func sync(world: Node2D) -> void:
	warden.visible = world.enemy_hp > 0
	if not warden.visible:
		return
	var at: Vector2 = world.render_enemy
	warden.position = Vector3(at.x, 0, at.y)
	warden.rotation.y = -world.render_enemy_heading
	body.rotation.x = -0.17 * sin(clampf(world.enemy_windup / world.WINDUP_TIME, 0.0, 1.0) * PI)
	var stride: float = world.render_stride
	limbs.left_leg.rotation.x = stride
	limbs.right_arm.rotation.x = stride
	limbs.right_leg.rotation.x = -stride
	limbs.left_arm.rotation.x = -stride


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
