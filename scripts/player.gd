extends CharacterBody3D

const SPEED := 7.0
const JUMP_VELOCITY := 10.0
const GRAVITY := 22.0
const MOUSE_SENSITIVITY := 0.0025
const CAMERA_HEIGHT := 2.5
const CAMERA_PITCH_MIN := -0.4
const CAMERA_PITCH_MAX := 0.5
const CAMERA_DIST_MIN := 3.0
const CAMERA_DIST_MAX := 16.0
const ZOOM_STEP := 1.0
# Minimum forward (Z) gain to count as landing on a new platform
const JUMP_Z_THRESHOLD := 2.0

var _camera: Camera3D
var _mesh_pivot: Node3D
var _anim_player: AnimationPlayer
var _current_anim := ""

var _cam_yaw := 0.0
var _cam_pitch := -0.2
var _cam_distance := 8.0

var _last_safe_position := Vector3.ZERO
var _furthest_z := -INF
var _was_on_floor := false


func _ready() -> void:
	_camera = $Camera3D
	_mesh_pivot = $MeshPivot
	_anim_player = find_child("AnimationPlayer", true, false)
	_last_safe_position = global_position
	_furthest_z = global_position.z
	_play_anim("Idle")
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_cam_yaw -= event.relative.x * MOUSE_SENSITIVITY
		_cam_pitch = clamp(
			_cam_pitch - event.relative.y * MOUSE_SENSITIVITY,
			CAMERA_PITCH_MIN,
			CAMERA_PITCH_MAX
		)

	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_distance = clamp(_cam_distance - ZOOM_STEP, CAMERA_DIST_MIN, CAMERA_DIST_MAX)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_distance = clamp(_cam_distance + ZOOM_STEP, CAMERA_DIST_MIN, CAMERA_DIST_MAX)

	if event is InputEventMagnifyGesture:
		# factor > 1.0 = pinch outward (zoom in), factor < 1.0 = pinch inward (zoom out)
		_cam_distance = clamp(_cam_distance / event.factor, CAMERA_DIST_MIN, CAMERA_DIST_MAX)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		# Launch forward in the direction the character is currently facing
		var facing := Vector3(sin(_mesh_pivot.rotation.y), 0.0, cos(_mesh_pivot.rotation.y))
		velocity.x = facing.x * SPEED
		velocity.z = facing.z * SPEED

	var raw := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var yaw_basis := Basis(Vector3.UP, _cam_yaw)
	var direction := yaw_basis * Vector3(raw.x, 0.0, raw.y)
	direction.y = 0.0
	direction = direction.normalized()

	if direction.length() > 0.1:
		_mesh_pivot.rotation.y = lerp_angle(_mesh_pivot.rotation.y, atan2(direction.x, direction.z), 0.15)

	if is_on_floor():
		# Full directional control on the ground
		if direction.length() > 0.1:
			velocity.x = direction.x * SPEED
			velocity.z = direction.z * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0.0, SPEED)
			velocity.z = move_toward(velocity.z, 0.0, SPEED)
	else:
		# In the air: allow gentle steering but preserve jump momentum
		if direction.length() > 0.1:
			velocity.x = lerp(velocity.x, direction.x * SPEED, 0.08)
			velocity.z = lerp(velocity.z, direction.z * SPEED, 0.08)

	move_and_slide()
	_update_camera()
	_update_animation(direction)
	_check_landing()

	# Record safe position every frame while grounded
	if is_on_floor():
		_last_safe_position = global_position

	if global_position.y < -20.0:
		_on_fall()

	_was_on_floor = is_on_floor()


func _check_landing() -> void:
	if not _was_on_floor and is_on_floor():
		if global_position.z > _furthest_z + JUMP_Z_THRESHOLD:
			_furthest_z = global_position.z
			GameState.add_score(10)
			GameState.post_message("You made it!  +10 gold", true)


func _on_fall() -> void:
	GameState.add_score(-5)
	GameState.post_message("You fell :(  -5 gold", false)
	# Respawn above the last platform the player stood on
	global_position = _last_safe_position + Vector3(0.0, 2.0, 0.0)
	velocity = Vector3.ZERO


func _update_camera() -> void:
	var offset := Vector3(
		sin(_cam_yaw) * cos(_cam_pitch) * _cam_distance,
		sin(_cam_pitch) * _cam_distance + CAMERA_HEIGHT,
		cos(_cam_yaw) * cos(_cam_pitch) * _cam_distance
	)
	_camera.global_position = global_position + offset
	_camera.look_at(global_position + Vector3(0.0, 1.2, 0.0))


func _update_animation(dir: Vector3) -> void:
	var next: String
	if not is_on_floor():
		next = "Jump_Idle" if velocity.y < 0.0 else "Jump"
	elif dir.length() > 0.1:
		next = "Run"
	else:
		next = "Idle"
	_play_anim(next)


func _play_anim(anim_name: String) -> void:
	if _anim_player == null or anim_name == _current_anim:
		return
	if _anim_player.has_animation(anim_name):
		_current_anim = anim_name
		_anim_player.play(anim_name)
