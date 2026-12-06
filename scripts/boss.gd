extends CharacterBody3D
## ============================================================================
##  TEMPLE BOSS (cubes and triangles only)
##  The final Guardian swaps its blocky body for the rune-dragon GLB.
## ============================================================================

const FINAL_BOSS_SCENE = preload("res://assets/models/final_boss/rune_dragon_guardian_godot4.glb")
const GOLEM_MODELS := {
	"rock": preload("res://assets/models/godot4_golems/rock.glb"),
	"fire": preload("res://assets/models/godot4_golems/fire.glb"),
	"plants": preload("res://assets/models/godot4_golems/forest.glb"),
	"ice": preload("res://assets/models/godot4_golems/ice.glb"),
	"water": preload("res://assets/models/godot4_golems/water.glb"),
	"poison": preload("res://assets/models/godot4_golems/poison.glb"),
	"thunder": preload("res://assets/models/godot4_golems/thunder.glb"),
	"uranium": preload("res://assets/models/godot4_golems/acid.glb"),
}
##  Every biome has its own boss. They all use this script and only change
##  their colours, size and one special ability:
##
##    none    - the Rock Golem: slow, very tough
##    burn    - sets you on fire (damage every second)
##    regen   - heals itself during the fight
##    slow    - your legs get heavy for a few seconds
##    push    - knocks you flying
##    poison  - damage every second, green version
##
##  THE LEASH: the boss remembers its temple (home). If it ever ends up more
##  than arena_radius away, it stops chasing and walks back inside. Bosses can
##  never leave their temple.
## ============================================================================

@export var boss_name := "ROCK GOLEM"
@export var max_hp := 160.0
@export var move_speed := 4.8
@export var touch_damage := 14.0
@export var coin_reward := 60
@export var ability := "none"
@export var stone_key := "magic_rock"
@export var stone_name := "Rock Magic Stone"
@export var biome_id := "rock"
@export var final_boss := false
@export var sky_boss := false
@export var wind_boss := false
@export var testing_practice := false
@export var body_color := Color(0.36, 0.31, 0.3)
@export var eye_color := Color(1.0, 0.45, 0.15)

var home := Vector3.ZERO
var arena_radius := 11.0

var hp := 160.0
var game                    ## set by game.gd before adding to the tree
var player: Node3D
var gravity := 18.0
var attack_timer := 0.0
var visual: Node3D
var visual_base_scale := Vector3.ONE
var returning_home := false
var status_marker: MeshInstance3D
var phase := 1
var base_boss_name := ""
var spike_timer := 0.0
var final_model: Node3D = null
var final_model_light: OmniLight3D = null

# Magic-stone effects that are ticking on this boss.
var burn_time := 0.0
var burn_dps := 0.0
var poison_time := 0.0
var poison_dps := 0.0
var slow_time := 0.0
var stun_time := 0.0
var dot_accum := 0.0


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	add_to_group("interactable")
	hp = max_hp
	base_boss_name = boss_name
	gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 18.0))
	_build_body()


# --------------------------------------------------------------- SHAPES ----
## A big blocky golem: cube legs, cube torso, cube head, two triangle horns.
func _build_body() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)

	if final_boss:
		_build_final_model()
		_create_status_marker(6.2)
		return

	if GOLEM_MODELS.has(biome_id):
		_build_golem_model(GOLEM_MODELS[biome_id])
		_create_status_marker(4.6)
		return

	var mat := Shapes.material(body_color)
	var dark := Shapes.material(body_color.darkened(0.35))
	var eye_mat := Shapes.material(eye_color, true)

	_add_part(Shapes.cube(Vector3(0.5, 0.7, 0.55)), mat, Vector3(-0.42, 0.35, 0))
	_add_part(Shapes.cube(Vector3(0.5, 0.7, 0.55)), mat, Vector3(0.42, 0.35, 0))
	_add_part(Shapes.cube(Vector3(1.7, 1.9, 1.3)), mat, Vector3(0, 1.15, 0))
	_add_part(Shapes.cube(Vector3(0.45, 1.5, 0.45)), mat, Vector3(-1.05, 1.35, 0))
	_add_part(Shapes.cube(Vector3(0.45, 1.5, 0.45)), mat, Vector3(1.05, 1.35, 0))
	_add_part(Shapes.cube(Vector3(1.1, 0.95, 1.05)), mat, Vector3(0, 2.45, 0))
	_add_part(Shapes.pyramid(0.42, 0.8), dark, Vector3(-0.34, 2.9, 0))
	_add_part(Shapes.pyramid(0.42, 0.8), dark, Vector3(0.34, 2.9, 0))

	for side in [-1.0, 1.0]:
		var eye := Shapes.cube_node(Vector3(0.2, 0.2, 0.1), eye_mat)
		eye.position = Vector3(side * 0.26, 2.5, -0.55)
		visual.add_child(eye)

	# A glowing gem in the chest, in the boss's element colour.
	var gem := Shapes.cube_node(Vector3(0.26, 0.26, 0.1), eye_mat)
	gem.position = Vector3(0, 1.5, -0.66)
	visual.add_child(gem)

	_create_status_marker(3.6)


func _create_status_marker(height: float = 3.6) -> void:
	status_marker = Shapes.cube_node(
		Vector3(0.26, 0.26, 0.26),
		Shapes.material(Color(1.0, 0.6, 0.2), true)
	)
	status_marker.position.y = height
	status_marker.visible = false
	add_child(status_marker)


func _build_golem_model(scene: PackedScene) -> void:
	var golem = scene.instantiate()
	golem.name = "GolemModel"
	golem.add_to_group("temple_boss_model")
	golem.scale = Vector3.ONE * 0.95
	# The golem models face +Z; the boss logic faces -Z.
	golem.rotation.y = PI
	visual.add_child(golem)
	_fix_model_meshes(golem, true)


## The exported golems have no vertex normals, which makes Godot draw only
## their shadows. Rebuild each mesh with generated normals and show both sides.
func _fix_model_meshes(root: Node3D, flat_shading: bool = false) -> void:
	for mesh_node in root.find_children("*", "MeshInstance3D", true, false):
		mesh_node.visible = true
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var source: Mesh = mesh_node.mesh
		if source == null:
			continue
		var rebuilt := ArrayMesh.new()
		for s in source.get_surface_count():
			var arrays: Array = source.surface_get_arrays(s)
			var verts = arrays[Mesh.ARRAY_VERTEX]
			if verts == null or verts.is_empty():
				continue
			var indices = arrays[Mesh.ARRAY_INDEX]
			var builder := SurfaceTool.new()
			builder.begin(Mesh.PRIMITIVE_TRIANGLES)
			if indices != null and indices.size() > 0:
				for index in indices:
					builder.add_vertex(verts[int(index)])
			else:
				for vertex in verts:
					builder.add_vertex(vertex)
			builder.generate_normals()
			var new_arrays: Array = builder.commit_to_arrays()
			var new_verts = new_arrays[Mesh.ARRAY_VERTEX]
			var normals = new_arrays[Mesh.ARRAY_NORMAL]
			if normals != null and new_verts != null and new_verts.size() > 0:
				var center := Vector3.ZERO
				for vertex in new_verts:
					center += vertex
				center /= float(new_verts.size())
				var score := 0.0
				for i in mini(new_verts.size(), normals.size()):
					var offset: Vector3 = new_verts[i] - center
					if offset.length() > 0.01:
						score += normals[i].dot(offset.normalized())
				if score < 0.0:
					for i in normals.size():
						normals[i] = -normals[i]
					new_arrays[Mesh.ARRAY_NORMAL] = normals
			var surface_index := rebuilt.get_surface_count()
			rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, new_arrays)
			var original_mat = source.surface_get_material(s)
			if original_mat is StandardMaterial3D:
				var fixed_mat: StandardMaterial3D = original_mat.duplicate()
				fixed_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				if flat_shading:
					fixed_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					fixed_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					var flat_color := fixed_mat.albedo_color
					flat_color.a = 1.0
					fixed_mat.albedo_color = flat_color
				rebuilt.surface_set_material(surface_index, fixed_mat)
			elif original_mat != null:
				rebuilt.surface_set_material(surface_index, original_mat)
		if rebuilt.get_surface_count() > 0:
			mesh_node.mesh = rebuilt


func _build_final_model() -> void:
	final_model = FINAL_BOSS_SCENE.instantiate()
	final_model.name = "RuneDragonModel"
	final_model.add_to_group("final_boss_model")
	final_model.scale = Vector3.ONE * 0.55
	# The model faces +Z; the boss logic faces -Z.
	final_model.rotation.y = PI
	visual.add_child(final_model)
	_fix_model_meshes(final_model)

	# The exported model includes a museum-style display base. Remove it.
	for part in final_model.find_children("*", "MeshInstance3D", true, false):
		var part_name := String(part.name)
		if part_name.contains("display base") or part_name.begins_with("base pixel stone"):
			part.queue_free()

	final_model_light = OmniLight3D.new()
	final_model_light.light_color = Color(0.45, 0.95, 1.0)
	final_model_light.light_energy = 1.4
	final_model_light.omni_range = 12.0
	final_model_light.position = Vector3(0, 2.8, 0)
	visual.add_child(final_model_light)

	if game != null and game.world_env != null and game.world_env.environment != null:
		game.world_env.environment.glow_enabled = true


func _add_part(mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = pos
	visual.add_child(part)


# --------------------------------------------------------------- MOVING ----
func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")

	if final_model_light != null:
		final_model_light.light_energy = 1.25 + sin(Time.get_ticks_msec() * 0.004) * 0.35

	_tick_status(delta)
	if hp <= 0.0:
		return

	if final_boss:
		_update_phases(delta)

	if not is_on_floor():
		velocity.y -= gravity * delta

	if stun_time > 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	# --- THE LEASH -------------------------------------------------------
	var from_home := Vector3(global_position.x - home.x, 0.0, global_position.z - home.z)
	returning_home = from_home.length() > arena_radius

	if returning_home:
		var back := (-from_home).normalized()
		velocity.x = back.x * _current_speed()
		velocity.z = back.z * _current_speed()
		_face(back, delta)
		move_and_slide()
		return

	# --- NORMAL FIGHTING -------------------------------------------------
	var to_player := Vector3.ZERO
	if player != null:
		to_player = player.global_position - global_position
		to_player.y = 0.0

	if player != null and to_player.length() < 32.0:
		_chase(to_player, delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)

	# Plants boss slowly heals while it fights.
	if ability == "regen" and hp < max_hp:
		hp = minf(max_hp, hp + 4.0 * delta)

	move_and_slide()


func _chase(to_player: Vector3, delta: float) -> void:
	var distance := to_player.length()
	var direction := to_player.normalized()
	velocity.x = direction.x * _current_speed()
	velocity.z = direction.z * _current_speed()
	_face(direction, delta)

	attack_timer = maxf(0.0, attack_timer - delta)
	if distance < 3.0 and attack_timer <= 0.0:
		attack_timer = 1.3
		player.take_damage(touch_damage)
		_use_ability(direction)
		_bounce()


func _use_ability(direction: Vector3) -> void:
	match ability:
		"burn":
			# Quick and painful.
			game.apply_dot(2.5, 6.0)
		"poison":
			# Slower, but it lasts longer.
			game.apply_dot(4.5, 3.0)
		"slow":
			player.apply_slow(2.5)
		"push":
			player.push(direction, 14.0)
		"shock":
			# Thunder: a zap that hurts and makes your legs heavy.
			player.apply_slow(1.5)
			game.apply_dot(1.2, 5.0)
		"radiation":
			# Uranium: poison and heavy legs.
			player.apply_slow(1.5)
			game.apply_dot(3.5, 3.0)
		"final":
			# The Eight-Stone Guardian uses every element at once.
			player.apply_slow(1.5)
			game.apply_dot(2.5, 4.0)
			player.push(direction, 9.0)


func _update_phases(delta: float) -> void:
	if phase < 2 and hp <= max_hp * (2.0 / 3.0):
		_enter_phase(2)
	if phase < 3 and hp <= max_hp * (1.0 / 3.0):
		_enter_phase(3)

	if phase == 2:
		spike_timer -= delta
		if spike_timer <= 0.0:
			spike_timer = 3.2
			_spawn_spike_wave()


func _enter_phase(new_phase: int) -> void:
	phase = new_phase
	if new_phase == 2:
		boss_name = base_boss_name + "  ·  PHASE 2"
		spike_timer = 0.7
		game._log("The Guardian raises its claws — spikes burst from the ground!")
	else:
		boss_name = base_boss_name + "  ·  PHASE 3"
		game.summon_final_army(global_position)
		game._log("The Guardian summons its army!")
	game.play_sound("roar")
	_bounce()


func _spawn_spike_wave() -> void:
	if game == null or player == null or not is_instance_valid(player):
		return
	for i in 5:
		var angle := TAU * float(i) / 5.0 + randf_range(-0.25, 0.25)
		var distance := randf_range(3.0, 8.0)
		var spot := player.global_position + Vector3(cos(angle) * distance, 0, sin(angle) * distance)
		spot.y = home.y
		var spike := Node3D.new()
		spike.name = "FinalSpike"
		game.add_child(spike)
		spike.global_position = spot
		spike.add_to_group("final_spikes")

		var warning := MeshInstance3D.new()
		var warning_disc := CylinderMesh.new()
		warning_disc.top_radius = 1.6
		warning_disc.bottom_radius = 1.6
		warning_disc.height = 0.04
		warning.mesh = warning_disc
		warning.material_override = game._glow_material(Color(1.0, 0.25, 0.15), 1.6)
		warning.position.y = 0.05
		spike.add_child(warning)

		var stone := MeshInstance3D.new()
		stone.mesh = Shapes.pyramid(1.25, 2.5)
		stone.material_override = game._material(Color(0.35, 0.16, 0.14))
		spike.add_child(stone)
		spike.scale = Vector3(1, 0.02, 1)
		_grow_spike(spike, spot)


func _grow_spike(spike: Node3D, spot: Vector3) -> void:
	await get_tree().create_timer(0.35).timeout
	if spike == null or not is_instance_valid(spike):
		return
	var tween := create_tween()
	tween.tween_property(spike, "scale", Vector3.ONE, 0.35)
	await get_tree().create_timer(0.42).timeout
	if player != null and is_instance_valid(player):
		if Vector2(player.global_position.x - spot.x,
				player.global_position.z - spot.z).length() < 2.2:
			player.take_damage(14.0)
			game.play_sound("hit")
	await get_tree().create_timer(0.5).timeout
	if spike != null and is_instance_valid(spike):
		spike.queue_free()


func _face(direction: Vector3, delta: float) -> void:
	# The boss's eyes are on its -Z side, so face -Z at the direction.
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 6.0 * delta)


func _current_speed() -> float:
	return move_speed * (0.5 if slow_time > 0.0 else 1.0)


# ------------------------------------------------------ MAGIC STONE HITS --
func _tick_status(delta: float) -> void:
	slow_time = maxf(0.0, slow_time - delta)
	stun_time = maxf(0.0, stun_time - delta)
	_update_status_marker(delta)

	var dps := 0.0
	if burn_time > 0.0:
		burn_time = maxf(0.0, burn_time - delta)
		dps += burn_dps
	if poison_time > 0.0:
		poison_time = maxf(0.0, poison_time - delta)
		dps += poison_dps

	if dps > 0.0:
		dot_accum += delta
		if dot_accum >= 0.5:
			var tick_damage := dps * dot_accum
			dot_accum = 0.0
			take_damage(tick_damage)


func _update_status_marker(delta: float) -> void:
	if status_marker == null:
		return
	var color := Color(0, 0, 0, 0)
	if burn_time > 0.0:
		color = Color(1.0, 0.45, 0.15)
	elif poison_time > 0.0:
		color = Color(0.4, 0.9, 0.3)
	elif stun_time > 0.0:
		color = Color(1.0, 0.95, 0.3)
	elif slow_time > 0.0:
		color = Color(0.4, 0.8, 1.0)

	status_marker.visible = color.a > 0.0
	if status_marker.visible:
		status_marker.rotation.y += delta * 2.0
		var mat := status_marker.material_override as StandardMaterial3D
		mat.albedo_color = color
		mat.emission = color


func apply_burn(seconds: float, dps: float) -> void:
	burn_time = maxf(burn_time, seconds)
	burn_dps = maxf(burn_dps, dps)


func apply_poison(seconds: float, dps: float) -> void:
	poison_time = maxf(poison_time, seconds)
	poison_dps = maxf(poison_dps, dps)


func apply_slow(seconds: float) -> void:
	slow_time = maxf(slow_time, seconds)


func apply_stun(seconds: float) -> void:
	stun_time = maxf(stun_time, seconds)


func knockback(direction: Vector3, force: float) -> void:
	if direction.length() < 0.01:
		return
	global_position += direction.normalized() * force


func take_damage(amount: float) -> void:
	hp -= amount
	_bounce()
	if hp <= 0.0:
		die()


func _bounce() -> void:
	if visual == null:
		return
	var tween := create_tween()
	tween.tween_property(visual, "scale", visual_base_scale * Vector3(1.1, 0.88, 1.1), 0.07)
	tween.tween_property(visual, "scale", visual_base_scale, 0.16)


func die() -> void:
	game.add_coins(coin_reward)
	game.play_sound("roar")
	if testing_practice:
		game._log("Practice boss defeated: %s." % boss_name)
		queue_free()
		return
	if final_boss:
		game.on_final_boss_defeated()
	elif sky_boss:
		game.on_sky_boss_defeated()
	elif wind_boss:
		game.on_wind_boss_defeated()
	else:
		game.on_boss_defeated(biome_id, stone_key, stone_name)
	queue_free()
