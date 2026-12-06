extends Node3D
## A tiny baby dragon that hatches from the Sky Dragon's egg.
## It flies after the player and carries a little blue light into dark caves.

var game
var visual: Node3D
var left_wing: Node3D
var right_wing: Node3D
var bob_time := 0.0
var follow_offset := Vector3(2.0, 2.2, 2.0)
var glow_light: OmniLight3D
var riding := false
var rider: Node3D = null
var level := 1
var spark_timer := 3.0
var floor_ray: RayCast3D


func _ready() -> void:
	add_to_group("pet_dragon")
	_build_body()
	floor_ray = RayCast3D.new()
	floor_ray.position = Vector3(0, 2.0, 0)
	floor_ray.target_position = Vector3(0, -4.0, 0)
	floor_ray.collision_mask = 1
	add_child(floor_ray)
	if game != null and game.player != null:
		floor_ray.add_exception(game.player)
		global_position = game.player.global_position + follow_offset
		_face_player(1.0)


func _process(delta: float) -> void:
	if game == null or game.player == null or not is_instance_valid(game.player):
		return

	if level >= 4:
		spark_timer -= delta
		if spark_timer <= 0.0:
			spark_timer = 2.0 if level >= 5 else 3.0
			_fire_spark()

	bob_time += delta
	if riding and rider != null and is_instance_valid(rider):
		var seat: Vector3 = rider.global_position + Vector3(0, -1.05, 0)
		global_position = global_position.lerp(seat, clampf(delta * 14.0, 0.0, 1.0))
		_clamp_above_floor()
		rotation.y = rider.visuals.rotation.y
		scale = Vector3.ONE * (1.55 + float(level - 1) * 0.1)
		if visual != null:
			visual.position.y = sin(bob_time * 4.0) * 0.06
		if left_wing != null:
			left_wing.rotation.z = 0.45 + sin(bob_time * 12.0) * 0.55
		if right_wing != null:
			right_wing.rotation.z = -0.45 - sin(bob_time * 12.0) * 0.55
		if glow_light != null:
			glow_light.light_energy = 1.8 + float(level - 1) * 0.3
		return

	scale = Vector3.ONE * (1.0 + float(level - 1) * 0.12)
	var wobble := Vector3(
		sin(bob_time * 0.7) * 0.4,
		sin(bob_time * 2.1) * 0.18,
		cos(bob_time * 0.6) * 0.4
	)
	var target: Vector3 = game.player.global_position + follow_offset + wobble
	var distance := global_position.distance_to(target)
	if distance > 35.0:
		global_position = target
	else:
		global_position = global_position.lerp(
			target, clampf(delta * (4.0 + float(level)), 0.0, 1.0)
		)
	_clamp_above_floor()
	_face_player(delta)

	if visual != null:
		visual.position.y = sin(bob_time * 3.0) * 0.08
	if left_wing != null:
		left_wing.rotation.z = 0.35 + sin(bob_time * 7.0) * 0.45
	if right_wing != null:
		right_wing.rotation.z = -0.35 - sin(bob_time * 7.0) * 0.45
	if glow_light != null:
		glow_light.light_energy = (1.2 + float(level) * 0.4) if game.in_cave \
			else (0.6 + float(level) * 0.2)


func set_level(value: int) -> void:
	level = clampi(value, 1, 5)


func _fire_spark() -> void:
	if game == null or game.player == null:
		return
	var candidates: Array = []
	for enemy in game.get_tree().get_nodes_in_group("enemy"):
		if enemy == null or not is_instance_valid(enemy):
			continue
		if "hp" in enemy and float(enemy.hp) <= 0.0:
			continue
		var distance: float = enemy.global_position.distance_to(game.player.global_position)
		if distance < 18.0:
			candidates.append({"enemy": enemy, "distance": distance})
	candidates.sort_custom(func(a, b): return float(a["distance"]) < float(b["distance"]))
	var max_targets := 2 if level >= 5 else 1
	for i in mini(max_targets, candidates.size()):
		_fire_spark_at(candidates[i]["enemy"])


func _fire_spark_at(target: Node3D) -> void:
	if target == null or not is_instance_valid(target):
		return
	var spark := MeshInstance3D.new()
	spark.name = "DragonSpark"
	spark.mesh = Shapes.octahedron(0.18, 0.45)
	spark.material_override = Shapes.material(Color(0.55, 1.0, 1.0), true)
	game.add_child(spark)
	spark.global_position = global_position + Vector3(0, 0.9, 0)
	spark.add_to_group("dragon_spark")
	if "hp" in target and float(target.hp) > 0.0:
		target.take_damage(14.0 if level >= 5 else 8.0)
		if game != null:
			game.play_sound("hit")
	var tween := create_tween()
	tween.tween_property(spark, "global_position",
		target.global_position + Vector3(0, 1.0, 0), 0.28)
	await tween.finished
	if spark != null and is_instance_valid(spark):
		spark.queue_free()


func _clamp_above_floor() -> void:
	if floor_ray == null:
		return
	floor_ray.force_raycast_update()
	if not floor_ray.is_colliding():
		return
	var floor_y := floor_ray.get_collision_point().y
	if global_position.y < floor_y + 0.42:
		global_position.y = floor_y + 0.42


func set_riding(value: bool, who: Node3D = null) -> void:
	riding = value
	rider = who
	if not riding:
		scale = Vector3.ONE
		if game != null and game.player != null:
			global_position = game.player.global_position + follow_offset


func _face_player(delta: float) -> void:
	if game == null or game.player == null:
		return
	var look: Vector3 = game.player.global_position - global_position
	look.y = 0.0
	if look.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-look.x, -look.z), 5.0 * delta)


func _build_body() -> void:
	visual = Node3D.new()
	add_child(visual)

	var body_mat := Shapes.material(Color(0.32, 0.72, 0.92))
	var belly_mat := Shapes.material(Color(0.72, 0.94, 1.0))
	var dark_mat := Shapes.material(Color(0.16, 0.38, 0.52))
	var horn_mat := Shapes.material(Color(1.0, 0.86, 0.38), true)
	var eye_mat := Shapes.material(Color(0.05, 0.08, 0.12))

	var body := Shapes.cube_node(Vector3(0.75, 0.65, 1.0), body_mat)
	body.position.y = 0.55
	visual.add_child(body)
	var belly := Shapes.cube_node(Vector3(0.55, 0.42, 0.7), belly_mat)
	belly.position = Vector3(0.0, 0.4, -0.2)
	visual.add_child(belly)

	var head := Shapes.cube_node(Vector3(0.62, 0.55, 0.6), body_mat)
	head.position = Vector3(0.0, 0.9, -0.55)
	visual.add_child(head)
	var snout := Shapes.cube_node(Vector3(0.38, 0.28, 0.35), belly_mat)
	snout.position = Vector3(0.0, 0.78, -0.9)
	visual.add_child(snout)
	for x in [-0.16, 0.16]:
		var eye := Shapes.cube_node(Vector3(0.08, 0.1, 0.05), eye_mat)
		eye.position = Vector3(x, 0.98, -0.86)
		visual.add_child(eye)

	for x in [-0.2, 0.2]:
		var horn := MeshInstance3D.new()
		horn.mesh = Shapes.octahedron(0.1, 0.28)
		horn.material_override = horn_mat
		horn.position = Vector3(x, 1.28, -0.45)
		visual.add_child(horn)

	left_wing = Node3D.new()
	left_wing.position = Vector3(-0.35, 0.72, 0.0)
	visual.add_child(left_wing)
	var left_mesh := Shapes.cube_node(Vector3(0.9, 0.08, 0.55), dark_mat)
	left_mesh.position.x = -0.45
	left_wing.add_child(left_mesh)

	right_wing = Node3D.new()
	right_wing.position = Vector3(0.35, 0.72, 0.0)
	visual.add_child(right_wing)
	var right_mesh := Shapes.cube_node(Vector3(0.9, 0.08, 0.55), dark_mat)
	right_mesh.position.x = 0.45
	right_wing.add_child(right_mesh)

	for i in 3:
		var tail := Shapes.cube_node(
			Vector3(0.28 - float(i) * 0.06, 0.24, 0.32),
			body_mat
		)
		tail.position = Vector3(0.0, 0.45 - float(i) * 0.04, 0.6 + float(i) * 0.28)
		visual.add_child(tail)

	for x in [-0.24, 0.24]:
		for z in [-0.28, 0.28]:
			var leg := Shapes.cube_node(Vector3(0.18, 0.3, 0.2), dark_mat)
			leg.position = Vector3(x, 0.18, z)
			visual.add_child(leg)

	glow_light = OmniLight3D.new()
	glow_light.light_color = Color(0.5, 0.9, 1.0)
	glow_light.light_energy = 0.9
	glow_light.omni_range = 8.0
	glow_light.position.y = 0.8
	add_child(glow_light)
