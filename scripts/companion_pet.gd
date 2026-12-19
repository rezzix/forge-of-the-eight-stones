extends Node3D
## A small friendly pet that follows one player.
## Each player can choose a Fox, Cat, Mini Golem or Phoenix in the
## Character Customizer. Pets bob along, spin and do a happy trick now and then.

var game
var owner_player: Node3D = null
var pet_kind := "fox"
var player_index := 0
var follow_offset := Vector3(1.8, 1.4, 1.5)
var accent_color := Color(0.24, 0.47, 0.86)
var visual: Node3D
var collar_material: StandardMaterial3D
var glow_light: OmniLight3D
var bob_time := 0.0
var trick_timer := 12.0
var trick_busy := false


func _ready() -> void:
	add_to_group("companion_pet")
	trick_timer = randf_range(10.0, 18.0)
	_build_pet()
	if game != null and owner_player != null and is_instance_valid(owner_player):
		global_position = owner_player.global_position + follow_offset


func _process(delta: float) -> void:
	if owner_player == null or not is_instance_valid(owner_player):
		return
	bob_time += delta
	var wobble := Vector3(
		sin(bob_time * 1.4) * 0.15,
		sin(bob_time * 2.6) * 0.10,
		cos(bob_time * 1.2) * 0.15
	)
	var target := owner_player.global_position + follow_offset + wobble
	if global_position.distance_to(target) > 28.0:
		global_position = target
	else:
		global_position = global_position.lerp(target, clampf(delta * 5.5, 0.0, 1.0))
	if visual != null:
		visual.position.y = sin(bob_time * 3.2) * 0.07
	var owner_yaw := rotation.y
	if "visuals" in owner_player and owner_player.visuals != null:
		owner_yaw = owner_player.visuals.rotation.y
	rotation.y = lerp_angle(rotation.y, owner_yaw, clampf(delta * 5.0, 0.0, 1.0))
	trick_timer -= delta
	if trick_timer <= 0.0:
		perform_trick()


func set_accent_color(color: Color) -> void:
	accent_color = color
	if collar_material != null:
		collar_material.albedo_color = color
		collar_material.emission = color


## A happy spin and little stretch. Called on a timer, or from tests.
func perform_trick() -> void:
	if trick_busy or visual == null or not is_instance_valid(visual):
		trick_timer = 18.0
		return
	trick_busy = true
	trick_timer = randf_range(18.0, 26.0)
	var start_rot := visual.rotation.y
	var tween := create_tween()
	tween.tween_property(visual, "rotation:y", start_rot + TAU, 0.7)
	tween.parallel().tween_property(visual, "scale", Vector3(1.16, 1.16, 1.16), 0.25)
	tween.tween_property(visual, "scale", Vector3.ONE, 0.45)
	await tween.finished
	if visual != null and is_instance_valid(visual):
		visual.rotation.y = start_rot
		visual.scale = Vector3.ONE
	trick_busy = false


func _build_pet() -> void:
	visual = Node3D.new()
	add_child(visual)
	match pet_kind:
		"cat":
			_build_cat()
		"golem":
			_build_golem()
		"phoenix":
			_build_phoenix()
		_:
			_build_fox()


func _build_fox() -> void:
	var fur := Color(0.9, 0.45, 0.16)
	var dark := Color(0.35, 0.18, 0.1)
	var cream := Color(0.98, 0.9, 0.78)
	_box(visual, Vector3(0.38, 0.32, 0.62), fur, Vector3(0, 0.36, 0))
	_box(visual, Vector3(0.34, 0.3, 0.32), fur, Vector3(0, 0.56, -0.35))
	_box(visual, Vector3(0.18, 0.13, 0.2), cream, Vector3(0, 0.5, -0.56))
	_box(visual, Vector3(0.12, 0.12, 0.3), cream, Vector3(0, 0.37, -0.04))
	_pyramid(visual, 0.16, 0.24, dark, Vector3(-0.11, 0.78, -0.35))
	_pyramid(visual, 0.16, 0.24, dark, Vector3(0.11, 0.78, -0.35))
	_box(visual, Vector3(0.06, 0.06, 0.04), dark, Vector3(-0.09, 0.61, -0.52))
	_box(visual, Vector3(0.06, 0.06, 0.04), dark, Vector3(0.09, 0.61, -0.52))
	_box(visual, Vector3(0.17, 0.17, 0.45), fur, Vector3(0, 0.42, 0.48), Vector3(0.45, 0, 0))
	_box(visual, Vector3(0.13, 0.13, 0.18), cream, Vector3(0, 0.55, 0.69), Vector3(0.45, 0, 0))
	for x in [-0.14, 0.14]:
		for z in [-0.2, 0.2]:
			_box(visual, Vector3(0.12, 0.24, 0.13), dark, Vector3(x, 0.12, z))
	_add_collar(visual, Vector3(0, 0.54, -0.18), Vector3(0.38, 0.08, 0.12))


func _build_cat() -> void:
	var fur := Color(0.62, 0.64, 0.72)
	var dark := Color(0.32, 0.34, 0.42)
	var pink := Color(0.95, 0.55, 0.65)
	_box(visual, Vector3(0.34, 0.3, 0.56), fur, Vector3(0, 0.36, 0))
	_box(visual, Vector3(0.32, 0.29, 0.3), fur, Vector3(0, 0.56, -0.32))
	_pyramid(visual, 0.15, 0.24, fur, Vector3(-0.1, 0.77, -0.32))
	_pyramid(visual, 0.15, 0.24, fur, Vector3(0.1, 0.77, -0.32))
	_pyramid(visual, 0.08, 0.12, pink, Vector3(-0.1, 0.79, -0.35))
	_pyramid(visual, 0.08, 0.12, pink, Vector3(0.1, 0.79, -0.35))
	var cat_eyes := Shapes.material(Color(0.3, 0.95, 0.55), true)
	_box_mesh(visual, Vector3(0.06, 0.06, 0.04), cat_eyes, Vector3(-0.08, 0.6, -0.48))
	_box_mesh(visual, Vector3(0.06, 0.06, 0.04), cat_eyes, Vector3(0.08, 0.6, -0.48))
	_box(visual, Vector3(0.05, 0.05, 0.04), pink, Vector3(0, 0.53, -0.49))
	_box(visual, Vector3(0.1, 0.1, 0.5), dark, Vector3(0, 0.5, 0.44), Vector3(-0.55, 0, 0))
	_box(visual, Vector3(0.08, 0.2, 0.08), dark, Vector3(0, 0.72, 0.62), Vector3(-0.25, 0, 0))
	for x in [-0.12, 0.12]:
		for z in [-0.18, 0.18]:
			_box(visual, Vector3(0.11, 0.24, 0.12), fur, Vector3(x, 0.12, z))
	_add_collar(visual, Vector3(0, 0.53, -0.16), Vector3(0.34, 0.075, 0.1))


func _build_golem() -> void:
	var rock := Color(0.45, 0.47, 0.54)
	var dark := Color(0.25, 0.27, 0.34)
	var gem := Shapes.material(Color(0.35, 0.9, 1.0), true)
	_box(visual, Vector3(0.5, 0.42, 0.46), rock, Vector3(0, 0.4, 0))
	_box(visual, Vector3(0.36, 0.3, 0.34), rock, Vector3(0, 0.73, -0.03))
	_box(visual, Vector3(0.16, 0.32, 0.18), dark, Vector3(-0.34, 0.4, 0))
	_box(visual, Vector3(0.16, 0.32, 0.18), dark, Vector3(0.34, 0.4, 0))
	_box(visual, Vector3(0.17, 0.2, 0.2), dark, Vector3(-0.14, 0.1, 0))
	_box(visual, Vector3(0.17, 0.2, 0.2), dark, Vector3(0.14, 0.1, 0))
	_box_mesh(visual, Vector3(0.07, 0.07, 0.04), gem, Vector3(-0.08, 0.76, -0.21))
	_box_mesh(visual, Vector3(0.07, 0.07, 0.04), gem, Vector3(0.08, 0.76, -0.21))
	_box_mesh(visual, Vector3(0.13, 0.07, 0.04), gem, Vector3(0, 0.48, -0.24))
	_box(visual, Vector3(0.54, 0.1, 0.5), dark, Vector3(0, 0.2, 0))
	_add_collar(visual, Vector3(0, 0.2, 0), Vector3(0.55, 0.1, 0.51))


func _build_phoenix() -> void:
	var flame := Color(0.95, 0.25, 0.12)
	var orange := Color(1.0, 0.55, 0.12)
	var yellow := Color(1.0, 0.88, 0.25)
	_box(visual, Vector3(0.34, 0.32, 0.48), flame, Vector3(0, 0.45, 0))
	_box(visual, Vector3(0.3, 0.3, 0.3), orange, Vector3(0, 0.69, -0.22))
	_box(visual, Vector3(0.12, 0.08, 0.18), yellow, Vector3(0, 0.64, -0.42))
	_pyramid(visual, 0.16, 0.34, yellow, Vector3(0, 0.86, -0.16))
	_box(visual, Vector3(0.48, 0.08, 0.3), orange, Vector3(-0.36, 0.55, 0.02), Vector3(0, 0, -0.35))
	_box(visual, Vector3(0.48, 0.08, 0.3), orange, Vector3(0.36, 0.55, 0.02), Vector3(0, 0, 0.35))
	_pyramid(visual, 0.15, 0.4, yellow, Vector3(-0.14, 0.66, 0.3), Vector3(-0.6, 0, 0))
	_pyramid(visual, 0.15, 0.4, yellow, Vector3(0.14, 0.66, 0.3), Vector3(-0.6, 0, 0))
	_pyramid(visual, 0.2, 0.48, flame, Vector3(0, 0.36, 0.48), Vector3(-1.1, 0, 0))
	var phoenix_eyes := Shapes.material(Color(1.0, 0.95, 0.4), true)
	_box_mesh(visual, Vector3(0.07, 0.07, 0.04), phoenix_eyes, Vector3(-0.08, 0.72, -0.37))
	_box_mesh(visual, Vector3(0.07, 0.07, 0.04), phoenix_eyes, Vector3(0.08, 0.72, -0.37))
	_add_collar(visual, Vector3(0, 0.61, -0.08), Vector3(0.32, 0.075, 0.12))
	glow_light = OmniLight3D.new()
	glow_light.light_color = Color(1.0, 0.55, 0.2)
	glow_light.light_energy = 1.1
	glow_light.omni_range = 4.0
	glow_light.position = Vector3(0, 0.7, 0)
	visual.add_child(glow_light)


func _add_collar(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	collar_material = Shapes.material(accent_color, true)
	var collar := Shapes.cube_node(size, collar_material)
	collar.position = pos
	parent.add_child(collar)


func _box(parent: Node3D, size: Vector3, color: Color, pos: Vector3,
		rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _box_mesh(parent, size, Shapes.material(color), pos, rot)


func _box_mesh(parent: Node3D, size: Vector3, mat: Material, pos: Vector3,
		rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := Shapes.cube_node(size, mat)
	node.position = pos
	node.rotation = rot
	parent.add_child(node)
	return node


func _pyramid(parent: Node3D, base: float, height: float, color: Color,
		pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.pyramid(base, height)
	node.material_override = Shapes.material(color)
	node.position = pos
	node.rotation = rot
	parent.add_child(node)
	return node
