extends Node3D

const PLATFORM_SCENE := preload("res://scenes/platform.tscn")
const PLAYER_SCENE := preload("res://scenes/player.tscn")

const NUM_PLATFORMS := 12
const Z_SPACING := 5.0
const X_SPREAD := 2.0
const Y_SPREAD := 2.0
const CHASM_DEPTH := 40.0


func _ready() -> void:
	_setup_environment()
	_setup_lighting()
	_build_world()
	_spawn_platforms()
	_spawn_player()
	_build_goal_trigger()
	_spawn_hud()


func _spawn_hud() -> void:
	var hud: CanvasLayer = preload("res://scripts/hud.gd").new()
	add_child(hud)


func _setup_environment() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()

	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.42, 0.72)
	sky_mat.sky_horizon_color = Color(0.65, 0.78, 0.88)
	sky_mat.ground_horizon_color = Color(0.55, 0.38, 0.22)
	sky_mat.ground_bottom_color = Color(0.22, 0.15, 0.08)
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_density = 0.012
	env.fog_light_color = Color(0.76, 0.62, 0.48)
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.1

	env_node.environment = env
	add_child(env_node)


func _setup_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.93, 0.76)
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.name = "FillLight"
	fill.light_energy = 0.3
	fill.light_color = Color(0.48, 0.58, 0.80)
	fill.rotation_degrees = Vector3(-20.0, -140.0, 0.0)
	add_child(fill)


func _build_world() -> void:
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.60, 0.36, 0.20)
	stone_mat.roughness = 1.0

	var ledge_mat := StandardMaterial3D.new()
	ledge_mat.albedo_color = Color(0.74, 0.71, 0.66)
	ledge_mat.roughness = 0.9

	var total_length := (NUM_PLATFORMS + 2) * Z_SPACING

	# Canyon left wall
	_make_wall(
		Vector3(-14.0, -CHASM_DEPTH * 0.5 + 5.0, total_length * 0.5),
		Vector3(12.0, CHASM_DEPTH, total_length + 20.0),
		stone_mat
	)
	# Canyon right wall
	_make_wall(
		Vector3(14.0, -CHASM_DEPTH * 0.5 + 5.0, total_length * 0.5),
		Vector3(12.0, CHASM_DEPTH, total_length + 20.0),
		stone_mat
	)
	# Canyon floor (far below, visual only)
	_make_wall(
		Vector3(0.0, -CHASM_DEPTH, total_length * 0.5),
		Vector3(30.0, 1.0, total_length + 20.0),
		stone_mat
	)

	# Start ledge (player begins here)
	_make_static_box(
		Vector3(0.0, -0.5, -2.0),
		Vector3(6.0, 1.0, 8.0),
		ledge_mat
	)
	# End ledge (goal)
	_make_static_box(
		Vector3(0.0, -0.5, (NUM_PLATFORMS + 1) * Z_SPACING + 2.0),
		Vector3(6.0, 1.0, 8.0),
		ledge_mat
	)


func _make_wall(pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	add_child(node)


func _make_static_box(pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
	var body := StaticBody3D.new()

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	body.position = pos
	add_child(body)


func _spawn_platforms() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337

	for i in range(NUM_PLATFORMS):
		var p: AnimatableBody3D = PLATFORM_SCENE.instantiate()

		var z := (i + 1) * Z_SPACING
		var x := rng.randf_range(-X_SPREAD, X_SPREAD)
		var y := rng.randf_range(-0.5, 1.0)  # modest height variation, always reachable
		p.position = Vector3(x, y, z)

		# Alternate movement types for variety
		# Vertical movers use a smaller distance so platforms stay reachable.
		# Max safe vertical displacement keeps top surface within 2.0m of spawn top.
		match i % 4:
			0:
				p.move_axis = Vector3(1.0, 0.0, 0.0)
				p.move_distance = rng.randf_range(1.2, 2.5)
			1:
				p.move_axis = Vector3(0.0, 1.0, 0.0)
				p.move_distance = rng.randf_range(0.5, 1.0)   # capped for reachability
			2:
				p.move_axis = Vector3(1.0, 0.0, 0.0)
				p.move_distance = rng.randf_range(1.5, 2.8)
			3:
				p.move_axis = Vector3(0.0, 1.0, 0.0)
				p.move_distance = rng.randf_range(0.5, 1.0)   # capped for reachability

		p.move_speed = rng.randf_range(0.6, 1.6)
		p.phase_offset = rng.randf_range(0.0, TAU)

		add_child(p)


func _spawn_player() -> void:
	var player: CharacterBody3D = PLAYER_SCENE.instantiate()
	player.position = Vector3(0.0, 2.0, 0.0)
	add_child(player)


var _goal_reached := false


func _build_goal_trigger() -> void:
	var area := Area3D.new()

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(6.0, 4.0, 8.0)
	col.shape = shape
	area.add_child(col)

	area.position = Vector3(0.0, 1.5, (NUM_PLATFORMS + 1) * Z_SPACING + 2.0)
	area.body_entered.connect(_on_goal_reached)
	add_child(area)


func _on_goal_reached(body: Node3D) -> void:
	if _goal_reached:
		return
	if body is CharacterBody3D:
		_goal_reached = true
		GameState.add_score(50)
		GameState.post_message("You made it and earned a bonus!  +50 gold", true)
